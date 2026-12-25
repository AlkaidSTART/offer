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
import 'router.dart';

const columns = ['公司名称', '岗位名称', '城市', '求职批次', '看板分组', '状态', '时间', '备注'];
String safeCell(String s) => RegExp(r'^\s*[=+@-]').hasMatch(s) ? "'$s" : s;

String encodeRecords(
  List<Application> list,
  bool json, {
  Map<String, dynamic>? options,
  List<String>? saved,
}) {
  if (json) {
    return jsonEncode({
      'version': 1,
      'records': list,
      'options': ?options,
      'saved': ?saved,
    });
  }
  return '\uFEFF${csv.encode([
    columns,
    for (final a in list.where((e) => e.visible)) [a.company, a.role, a.city, a.batch, a.stage, a.status, a.time, a.events.first['note'] ?? ''].map(safeCell).toList(),
  ])}';
}

class ImportPlan {
  final added = <Application>[], conflicts = <Application>[];
  final errors = <String>[];
  Map<String, dynamic>? options;
  List<String>? saved;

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
      if (parsed['options'] is Map) {
        options = Map<String, dynamic>.from(parsed['options'] as Map);
      }
      if (parsed['saved'] is List) {
        saved = [for (final s in parsed['saved'] as List) s.toString()];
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
    final p = paletteOf(context);
    final rows = ref.watch(board);
    final visibleCount = rows.where((a) => a.visible).length;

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
          await context.pushImportPreview(file.name, plan);
        } else {
          final bytes = Uint8List.fromList(
            utf8.encode(
              encodeRecords(
                ref.read(board),
                json,
                options: json ? ref.read(settings) : null,
                saved: json
                    ? ref.read(storage)?.getStringList('ui.saved')
                    : null,
              ),
            ),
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
              fileNameOverrides: ['OfferBird.$ext'],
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

    Widget item(
      String label,
      String sub,
      bool json,
      bool read,
    ) => ListTile(
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: p.track,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(
          json ? Icons.data_object_rounded : Icons.table_chart_outlined,
          color: p.textPrimary,
          size: 18.5,
        ),
      ),
      title: Text(
        label,
        style: TextStyle(fontWeight: FontWeight.w700, color: p.textPrimary),
      ),
      subtitle: Text(
        sub,
        style: TextStyle(fontSize: 12, color: p.textSecondary),
      ),
      trailing: pill(
        read ? (json ? '恢复' : '导入') : '导出',
        () => run(json, read),
        selected: !read,
      ),
    );

    return PageBody('数据导入与导出', [
      section('完整备份（JSON）', dotColor: p.accent),
      group([
        item(
          '导出 JSON 备份',
          '共 ${rows.length} 条记录，含配置与收藏',
          true,
          false,
        ),
        item('从 JSON 恢复', '支持预览新增、冲突与错误', true, true),
      ]),
      section('表格迁移（CSV）', dotColor: p.stageApplied),
      group([
        item('导入 CSV', '须包含「公司名称」列', false, true),
        item('导出 CSV', '导出当前 $visibleCount 条有效记录', false, false),
      ]),
      gap,
      Glass(
        ListTile(
          leading: Icon(Icons.lock_outline_rounded, color: p.accent),
          title: Text(
            '隐私提示',
            style: TextStyle(fontWeight: FontWeight.w700, color: p.textPrimary),
          ),
          subtitle: Text(
            '备份文件仅存于你选择的位置，包含个人求职信息，请妥善保管。',
            style: TextStyle(color: p.textSecondary, fontSize: 12.5),
          ),
        ),
      ),
    ], subtitle: '所有备份与迁移均在本地完成');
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
    final pal = paletteOf(context);
    final p = widget.plan, n = p.added.length + keepBoth.length;
    return PageBody('导入预览', [
      Glass(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Row(
            children: [
              for (final (i, (label, num, color)) in [
                ('新增', p.added.length, pal.success),
                ('冲突', p.conflicts.length, pal.warning),
                ('错误', p.errors.length, pal.danger),
              ].indexed)
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: pal.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$num',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w800,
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
        section('冲突（${p.conflicts.length}）', dotColor: pal.warning),
        group([
          for (final a in p.conflicts)
            ListTile(
              leading: Logo(a.company, source: logoSourceFor(a)),
              title: Text(
                a.company,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: pal.textPrimary,
                ),
              ),
              subtitle: Text(
                a.role,
                style: TextStyle(color: pal.textSecondary),
              ),
              trailing: pill(
                keepBoth.contains(a) ? '同时保留' : '保留本地',
                () => setState(() {
                  if (!keepBoth.remove(a)) keepBoth.add(a);
                }),
                selected: keepBoth.contains(a),
              ),
            ),
        ]),
      ],
      if (p.errors.isNotEmpty) ...[
        section('错误（${p.errors.length}）', dotColor: pal.danger),
        group([
          for (final e in p.errors)
            ListTile(
              leading: Icon(Icons.error_outline, color: pal.danger),
              title: Text(e, style: TextStyle(color: pal.textPrimary)),
            ),
        ]),
      ],
      if (p.added.isNotEmpty) ...[
        section('新增记录', dotColor: pal.success),
        group([
          for (final a in p.added.take(6))
            ListTile(
              leading: Logo(a.company, source: logoSourceFor(a)),
              title: Text(
                a.company,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: pal.textPrimary,
                ),
              ),
              subtitle: Text(
                a.role,
                style: TextStyle(color: pal.textSecondary),
              ),
              trailing: StatusBadge(a.stage, color: stageColorOf(pal, a.stage)),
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
                  final currentOpts = ref.read(settings);
                  final config = ref.read(settings.notifier),
                      records = ref.read(board.notifier);
                  final mergedOpts = {
                    ...currentOpts,
                    if (p.options != null) ...p.options!,
                  };
                  mergedOpts['batches'] = {
                    ...batchNames(mergedOpts),
                    ...rows.map((a) => a.batch),
                  }.toList();
                  mergedOpts['groups'] = {
                    ...groupNames(mergedOpts),
                    ...rows.map((a) => a.stage),
                  }.toList();
                  await config.replaceAll(mergedOpts);
                  if (p.saved != null) {
                    await ref
                        .read(storage)
                        ?.setStringList('ui.saved', p.saved!);
                  }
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
