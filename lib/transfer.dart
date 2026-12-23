import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';

const columns = ['公司名称', '岗位名称', '城市', '求职批次', '看板分组', '状态', '时间', '备注'];
String safeCell(String s) => RegExp(r'^\s*[=+@-]').hasMatch(s) ? "'$s" : s;
String encodeRecords(List<Application> list, bool json) {
  if (json) return jsonEncode({'version': 1, 'records': list});
  return '\uFEFF${csv.encode([
    columns,
    for (final a in list.where((e) => e.visible)) [a.company, a.role, a.city, a.batch, a.stage, a.status, a.time, a.events.first['note'] ?? ''].map(safeCell).toList(),
  ])}';
}

class ImportPlan {
  final added = <Application>[], conflicts = <Application>[];
  final errors = <String>[];
  ImportPlan(String data, bool json, List<Application> existing) {
    Object key(Application a) =>
        (a.company, a.role, a.batch, json ? a.events.last['time'] : a.time);
    final known = existing.map(key).toSet();
    void add(Application a) {
      if (a.company.trim().isEmpty ||
          a.events.isEmpty ||
          a.events.any(
            (e) =>
                e['stage'] == null ||
                e['status'] == null ||
                e['time'] == null ||
                e['note'] == null ||
                e.containsKey('scheduled') &&
                    DateTime.tryParse(e['scheduled']!) == null,
          )) {
        throw const FormatException();
      }
      if (a.remaining > 0) (known.add(key(a)) ? added : conflicts).add(a);
    }

    if (json) {
      final parsed = jsonDecode(data);
      if (parsed['version'] != 1) throw const FormatException();
      for (final row in parsed['records'] as List) {
        add(Application.fromJson(row));
      }
    } else {
      final table = csv.decode(data.replaceFirst('\uFEFF', ''));
      if (table.isEmpty || !table.first.contains(columns.first)) {
        throw const FormatException();
      }
      for (final (i, row) in table.skip(1).indexed) {
        String cell(int n, [String fallback = '']) {
          final idx = table.first.indexOf(columns[n]);
          final s = idx < 0 || idx >= row.length
              ? ''
              : row[idx].toString().trim();
          return s.isEmpty ? fallback : s;
        }

        if (cell(0).isEmpty) {
          errors.add('第 ${i + 2} 行 · 缺少公司名称');
          continue;
        }
        add(
          Application(cell(0), cell(1), cell(2), cell(3, batches.first), [
            event(cell(4, '已投递'), cell(5, '已投递'), cell(6, '未记录'), cell(7)),
          ]),
        );
      }
    }
  }
}

class TransferPage extends ConsumerWidget {
  const TransferPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> run(bool json, bool read) async {
      final ext = json ? 'json' : 'csv';
      try {
        if (read) {
          final file = await openFile(
            acceptedTypeGroups: [
              XTypeGroup(
                label: ext,
                extensions: [ext],
                uniformTypeIdentifiers: [
                  json ? 'public.json' : 'public.comma-separated-values-text',
                ],
                mimeTypes: [json ? 'application/json' : 'text/csv'],
              ),
            ],
          );
          if (file == null || !context.mounted) return;
          if (await file.length() > 5 * 1024 * 1024) {
            throw const FormatException();
          }
          final data = await file.readAsString();
          if (!context.mounted) return;
          final plan = ImportPlan(data, json, ref.read(board));
          await pushPage(context, ImportPage(file.name, plan));
        } else {
          final bytes = Uint8List.fromList(
            utf8.encode(encodeRecords(ref.read(board), json)),
          );
          final box = context.findRenderObject() as RenderBox;
          await SharePlus.instance.share(
            ShareParams(
              files: [
                XFile.fromData(
                  bytes,
                  mimeType: json ? 'application/json' : 'text/csv',
                ),
              ],
              fileNameOverrides: ['Offer.$ext'],
              sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
            ),
          );
          Haptics.success();
        }
      } catch (_) {
        Haptics.error();
        if (context.mounted) {
          notice(
            context,
            read ? '读取失败，请检查文件格式、公司名称列及大小（限 5 MB）' : '当前设备无法分享文件',
          );
        }
      }
    }

    Widget item(String label, bool json, bool read) => ListTile(
      leading: Icon(json ? Icons.data_object : Icons.table_chart_outlined),
      title: Text(label),
      trailing: pill(
        read ? (json ? '恢复' : '导入') : '导出',
        () => run(json, read),
        selected: true,
      ),
    );
    return PageBody('数据导入与导出', [
      section('投递记录备份'),
      group([item('导出 JSON 备份', true, false), item('从 JSON 恢复', true, true)]),
      section('表格迁移'),
      group([item('导入 CSV', false, true), item('导出 CSV', false, false)]),
      gap,
      const Text('CSV 须包含「公司名称」列，仅保存当前进展。JSON 包含投递历史和归档，不含偏好与收藏。'),
      gap,
      group([
        const ListTile(
          leading: Icon(Icons.lock_outline),
          title: Text('隐私提示'),
          subtitle: Text('备份文件包含个人信息，请妥善保管。'),
        ),
      ]),
    ]);
  }
}

class ImportPage extends ConsumerStatefulWidget {
  final String filename;
  final ImportPlan plan;
  const ImportPage(this.filename, this.plan, {super.key});
  @override
  ConsumerState<ImportPage> createState() => _ImportState();
}

class _ImportState extends ConsumerState<ImportPage> {
  bool busy = false;
  final keepBoth = <Application>{};
  @override
  Widget build(BuildContext context) {
    final p = widget.plan, n = p.added.length + keepBoth.length;
    return PageBody('导入预览', [
      Glass(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Row(
            children: [
              for (final (i, (label, num, color)) in [
                ('新增', p.added.length, green),
                ('冲突', p.conflicts.length, Colors.orange),
                ('错误', p.errors.length, Colors.red),
              ].indexed)
                Expanded(
                  child: Column(
                    children: [
                      Text(label),
                      Text(
                        '$num',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 26,
                        ),
                      ),
                    ],
                  ).popIn(index: i),
                ),
            ],
          ),
        ),
      ),
      if (p.conflicts.isNotEmpty) ...[
        section('冲突（${p.conflicts.length}）'),
        group([
          for (final a in p.conflicts)
            ListTile(
              leading: Logo(a.company),
              title: Text(a.company),
              subtitle: Text(a.role),
              trailing: pill(
                keepBoth.contains(a) ? '同时保留' : '保留本地',
                () => setState(() {
                  if (!keepBoth.remove(a)) keepBoth.add(a);
                }),
                selected: true,
              ),
            ),
        ]),
      ],
      if (p.errors.isNotEmpty) ...[
        section('错误（${p.errors.length}）'),
        group([
          for (final e in p.errors)
            ListTile(
              leading: const Icon(Icons.error_outline, color: Colors.red),
              title: Text(e),
            ),
        ]),
      ],
      if (p.added.isNotEmpty) ...[
        section('新增记录'),
        group([
          for (final a in p.added.take(6))
            ListTile(
              leading: Logo(a.company),
              title: Text(a.company),
              subtitle: Text(a.role),
              trailing: Text(a.stage),
            ),
        ]),
      ],
      primary(
        '导入 $n 条记录',
        busy || n == 0
            ? null
            : () async {
                setState(() => busy = true);
                try {
                  final rows = [...p.added, ...keepBoth, ...ref.read(board)];
                  final options = ref.read(settings);
                  final config = ref.read(settings.notifier),
                      records = ref.read(board.notifier);
                  await config.put(
                    'batches',
                    {
                      ...batchNames(options),
                      ...rows.map((a) => a.batch),
                    }.toList(),
                  );
                  await config.put(
                    'groups',
                    {
                      ...groupNames(options),
                      ...rows.map((a) => a.stage),
                    }.toList(),
                  );
                  await records.replace(rows);
                  Haptics.success();
                  if (context.mounted) {
                    notice(context, '已导入 $n 条记录');
                    Navigator.pop(context);
                  }
                } catch (_) {
                  Haptics.error();
                  if (context.mounted) {
                    setState(() => busy = false);
                    notice(context, '导入失败');
                  }
                }
              },
      ),
    ], subtitle: widget.filename);
  }
}
