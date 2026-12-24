import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';

class BatchesPage extends ConsumerWidget {
  final String current;
  const BatchesPage(this.current, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = paletteOf(context);
    final opts = ref.watch(settings),
        all = batchNames(opts),
        rows = ref.watch(board);
    final archived = List<String>.from(opts['past'] ?? ['2026 秋招']);
    final store = ref.read(settings.notifier);
    return PageBody('求职批次', [
      for (final past in [false, true]) ...[
        section(
          past ? '已归档' : '进行中',
          dotColor: past ? p.stageEnded : p.accent,
        ),
        group([
          for (final name in all.where((n) => archived.contains(n) == past))
            ListTile(
              tileColor: current == name
                  ? p.accentSoft.withValues(alpha: p.isDark ? 0.55 : 0.72)
                  : null,
              leading: Icon(
                current == name
                    ? Icons.check_circle_rounded
                    : Icons.calendar_month_outlined,
                color: current == name ? p.accent : p.textSecondary,
              ),
              title: Text(
                name,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              subtitle: Text(
                '${rows.where((a) => a.batch == name && a.visible).length} 条记录',
                style: TextStyle(color: p.textSecondary, fontSize: 12.5),
              ),
              onTap: () => Navigator.pop(context, name),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: '重命名批次',
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 19,
                      color: p.textSecondary,
                    ),
                    onPressed: () async {
                      final renamed = await input(
                        context,
                        '重命名批次',
                        name,
                        '如 2027 秋招',
                      );
                      if (!context.mounted ||
                          renamed == null ||
                          renamed.isEmpty ||
                          renamed == name) {
                        return;
                      }
                      if (all.contains(renamed) || renamed == '全部批次') {
                        Haptics.error();
                        notice(context, '批次名称已存在');
                        return;
                      }
                      final nextBatches = [
                        for (final b in all) b == name ? renamed : b,
                      ];
                      final nextArchived = [
                        for (final b in archived) b == name ? renamed : b,
                      ];
                      final updatedRows = [
                        for (final a in rows)
                          a.batch == name
                              ? a.editBasics(
                                  company: a.company,
                                  role: a.role,
                                  city: a.city,
                                  batch: renamed,
                                  info: a.info,
                                )
                              : a,
                      ];
                      await store.put('batches', nextBatches);
                      await store.put('past', nextArchived);
                      if (opts['current'] == name) {
                        await store.put('current', renamed);
                      }
                      await ref.read(board.notifier).replace(updatedRows);
                      Haptics.success();
                    },
                  ),
                  IconButton(
                    tooltip: past ? '恢复批次' : '归档批次',
                    icon: Icon(
                      past ? Icons.unarchive_outlined : Icons.archive_outlined,
                      size: 20,
                      color: p.textSecondary,
                    ),
                    onPressed: () {
                      if (!past &&
                          all.where((n) => !archived.contains(n)).length == 1) {
                        Haptics.error();
                        notice(context, '请保留一个进行中的批次');
                        return;
                      }
                      if (!archived.remove(name)) {
                        archived.add(name);
                        Haptics.warning();
                      } else {
                        Haptics.success();
                      }
                      store.put('past', archived);
                    },
                  ),
                ],
              ),
            ),
        ]),
      ],
      primary('＋ 新增批次', () async {
        final name = await input(context, '新增批次', '', '如 2027 秋招');
        if (!context.mounted || name == null || name.isEmpty) return;
        if (all.contains(name) || name == '全部批次') {
          Haptics.error();
          notice(context, '批次名称已存在');
          return;
        }
        await store.put('batches', [name, ...all]);
        Haptics.success();
        if (context.mounted) Navigator.pop(context, name);
      }),
    ], subtitle: '点按切换当前默认批次');
  }
}

const palette = statusPalette;

class BoardSettings extends ConsumerStatefulWidget {
  const BoardSettings({super.key});
  @override
  ConsumerState<BoardSettings> createState() => _BoardSettingsState();
}

class _BoardSettingsState extends ConsumerState<BoardSettings> {
  String expanded = '面试中';
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final opts = ref.watch(settings),
        names = groupNames(opts),
        items = statuses(opts);
    final store = ref.read(settings.notifier);
    return PageBody('看板与状态', [
      ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: names.length,
        onReorderItem: (a, b) {
          Haptics.impact();
          names.insert(b, names.removeAt(a));
          store.put('groups', names);
        },
        itemBuilder: (c, i) {
          final name = names[i], open = expanded == name;
          final dot = stageColorOf(p, name);
          final ids = [
            for (final (index, item) in items.indexed)
              if (item['group'] == name) index,
          ];
          return Padding(
            key: ValueKey(name),
            padding: const EdgeInsets.only(bottom: 10),
            child: Glass(
              Column(
                children: [
                  ListTile(
                    leading: ReorderableDragStartListener(
                      index: i,
                      child: Icon(Icons.drag_indicator, color: p.textTertiary),
                    ),
                    title: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: dot,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            name,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16.5,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                        if (ids.isNotEmpty) MiniTag('${ids.length}'),
                      ],
                    ),
                    trailing: AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: Icon(Icons.expand_more, color: p.textSecondary),
                    ),
                    onTap: () {
                      Haptics.tap();
                      setState(() => expanded = open ? '' : name);
                    },
                  ),
                  Collapsible(
                    open: open,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 10, 12),
                      child: Column(
                        children: [
                          ReorderableListView.builder(
                            shrinkWrap: true,
                            primary: false,
                            physics: const NeverScrollableScrollPhysics(),
                            buildDefaultDragHandles: false,
                            itemCount: ids.length,
                            onReorderItem: (from, to) {
                              Haptics.impact();
                              final sorted = ids
                                  .map((index) => items[index])
                                  .toList();
                              sorted.insert(to, sorted.removeAt(from));
                              for (final (n, id) in ids.indexed) {
                                items[id] = sorted[n];
                              }
                              store.put('statuses', items);
                            },
                            itemBuilder: (context, n) {
                              final index = ids[n], s = items[index];
                              final statusColor = statusColorFromIndex(
                                p,
                                s['color'] as int?,
                                name,
                              );
                              return ListTile(
                                key: ValueKey(s['name']),
                                leading: ReorderableDragStartListener(
                                  index: n,
                                  child: Icon(
                                    Icons.drag_indicator,
                                    color: p.textTertiary,
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: statusColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        s['name'],
                                        style: TextStyle(
                                          color: s['off'] == true
                                              ? p.textTertiary
                                              : p.textPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: s['off'] == true
                                    ? Text(
                                        '已停用',
                                        style: TextStyle(
                                          color: p.textTertiary,
                                          fontSize: 12,
                                        ),
                                      )
                                    : null,
                                trailing: Icon(
                                  Icons.chevron_right_rounded,
                                  color: p.textTertiary,
                                ),
                                onTap: () => pushPage(
                                  context,
                                  StatusEditor(name, index: index),
                                ),
                              );
                            },
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: pill(
                                '＋ 添加状态',
                                () => pushPage(context, StatusEditor(name)),
                                selected: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      primary('＋ 新增分组', () async {
        final name = await input(context, '新增分组', '', '分组名称');
        if (!context.mounted || name == null || name.isEmpty) return;
        if (names.contains(name) || name == '全部') {
          Haptics.error();
          notice(context, '已有该分组');
          return;
        }
        Haptics.success();
        setState(() => expanded = name);
        store.put('groups', [...names, name]);
      }),
    ], subtitle: '拖动左侧手柄调整看板顺序');
  }
}

class StatusEditor extends ConsumerStatefulWidget {
  final String groupName;
  final int? index;
  const StatusEditor(this.groupName, {this.index, super.key});
  @override
  ConsumerState<StatusEditor> createState() => _StatusEditorState();
}

class _StatusEditorState extends ConsumerState<StatusEditor> {
  late final items = statuses(ref.read(settings));
  late final Map<String, dynamic> item = widget.index == null
      ? {
          'name': '',
          'color': 4,
          'group': widget.groupName,
          'category': stages.contains(widget.groupName)
              ? widget.groupName
              : '面试中',
        }
      : Map<String, dynamic>.from(items[widget.index!]);
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final name = item['name'] as String;
    final previewColor = statusColorFromIndex(
      p,
      item['color'] as int?,
      item['group'] as String,
    );
    Widget option(
      String label,
      String key,
      IconData icon,
      List<String> values,
    ) => setting(icon, label, item[key], () async {
      final value = await choose(context, label, values, item[key]);
      if (mounted && value != null) setState(() => item[key] = value);
    });
    return PageBody(widget.index == null ? '添加状态' : '编辑状态', [
      Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Transform.scale(
            scale: 1.25,
            child: StatusBadge(
              name.isEmpty ? '新状态预览' : name,
              color: previewColor,
            ),
          ),
        ),
      ),
      gap,
      group([
        setting(
          Icons.sell_outlined,
          '状态名称',
          name.isEmpty ? '填写' : name,
          () async {
            final v = await input(context, '状态名称', name, '如 主管面');
            if (mounted && v != null) setState(() => item['name'] = v);
          },
        ),
        option(
          '所属分组',
          'group',
          Icons.layers_outlined,
          groupNames(ref.read(settings)),
        ),
        option('统计类别', 'category', Icons.pie_chart_outline, stages),
      ]),
      gap,
      Glass(
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '标签颜色',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15.5,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final (i, color) in statusPalette.indexed)
                    PressScale(
                      scale: 0.88,
                      haptic: true,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => item['color'] = i),
                        child: AnimatedScale(
                          scale: item['color'] == i ? 1.14 : 1.0,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutBack,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(color),
                              border: Border.all(
                                color: item['color'] == i
                                    ? p.textPrimary
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: item['color'] == i
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      gap,
      group([
        SwitchListTile.adaptive(
          secondary: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.pause_circle_outline, color: p.accent, size: 18),
          ),
          title: Text(
            '停用状态',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
            ),
          ),
          value: item['off'] == true,
          onChanged: (v) {
            Haptics.tap();
            setState(() => item['off'] = v);
          },
        ),
        setting(Icons.history, '历史记录', '保留原名称', null),
      ]),
      primary(
        '保存修改',
        name.isEmpty
            ? null
            : () async {
                final existingIdx = widget.index;
                if (items.indexed.any(
                  (entry) =>
                      entry.$1 != existingIdx &&
                      entry.$2['name'] == name &&
                      entry.$2['group'] == item['group'],
                )) {
                  Haptics.error();
                  notice(context, '此分组已有同名状态');
                  return;
                }
                if (existingIdx == null) {
                  items.add(item);
                } else {
                  items[existingIdx] = item;
                }
                await ref.read(settings.notifier).put('statuses', items);
                Haptics.success();
                if (context.mounted) Navigator.pop(context);
              },
      ),
      if (widget.index != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: OutlinedButton.icon(
            icon: Icon(Icons.delete_outline, color: p.danger, size: 18),
            label: Text('删除此状态', style: TextStyle(color: p.danger)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: p.danger.withValues(alpha: 0.35)),
            ),
            onPressed: () async {
              final ok = await confirmDialog(
                context,
                title: '删除状态',
                message: '确定删除「$name」吗？已有历史记录仍保留原名称。',
                confirmLabel: '删除',
                destructive: true,
              );
              if (!ok || !mounted) return;
              items.removeAt(widget.index!);
              await ref.read(settings.notifier).put('statuses', items);
              Haptics.warning();
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ),
    ]);
  }
}
