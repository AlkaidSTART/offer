import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';

/// Helper to rename a batch across settings and all existing applications.
Future<String?> renameBatch(
  BuildContext context,
  WidgetRef ref,
  String oldName,
) async {
  final opts = ref.read(settings);
  final all = batchNames(opts);
  final archived = List<String>.from(opts['past'] ?? ['2026 秋招']);
  final rows = ref.read(board);
  final store = ref.read(settings.notifier);

  final renamed = await input(context, '修改批次名称', oldName, '如 2027 秋招');
  if (!context.mounted ||
      renamed == null ||
      renamed.isEmpty ||
      renamed == oldName) {
    return null;
  }
  if (all.contains(renamed) || renamed == '全部批次') {
    Haptics.error();
    notice(context, '批次名称已存在');
    return null;
  }
  final nextBatches = [for (final b in all) b == oldName ? renamed : b];
  final nextArchived = [for (final b in archived) b == oldName ? renamed : b];
  final updatedRows = [
    for (final a in rows)
      a.batch == oldName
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
  if (opts['current'] == oldName) {
    await store.put('current', renamed);
  }
  await ref.read(board.notifier).replace(updatedRows);
  Haptics.success();
  return renamed;
}

/// Helper to create a new batch and persist it.
Future<String?> createBatch(BuildContext context, WidgetRef ref) async {
  final opts = ref.read(settings);
  final all = batchNames(opts);
  final name = await input(context, '新增批次', '', '如 2027 秋招');
  if (!context.mounted || name == null || name.isEmpty) return null;
  if (all.contains(name) || name == '全部批次') {
    Haptics.error();
    notice(context, '批次名称已存在');
    return null;
  }
  await ref.read(settings.notifier).put('batches', [name, ...all]);
  Haptics.success();
  return name;
}

/// Rich bottom sheet for selecting, creating, and editing job-search batches inline.
Future<String?> pickBatch(
  BuildContext context,
  WidgetRef ref,
  String current, {
  bool includeAll = false,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (ctx) => Consumer(
    builder: (ctx, sheetRef, _) {
      final p = paletteOf(ctx);
      final opts = sheetRef.watch(settings);
      final all = batchNames(opts);
      final archived = List<String>.from(opts['past'] ?? ['2026 秋招']);
      final activeList = all.where((b) => !archived.contains(b)).toList();
      final rows = sheetRef.watch(board);

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        '求职批次',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: const Text('管理全部'),
                    onPressed: () async {
                      Haptics.tick();
                      Navigator.pop(ctx);
                      final chosen = await pushPage<String>(
                        context,
                        BatchesPage(current),
                      );
                      if (chosen != null) {
                        await ref.read(settings.notifier).put('current', chosen);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(ctx).height * 0.45,
                ),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (includeAll)
                      ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        tileColor: current == '全部批次' ? p.track : null,
                        leading: IconBadge(
                          current == '全部批次'
                              ? Icons.check_circle_rounded
                              : Icons.all_inclusive_rounded,
                          size: 36,
                          iconSize: 18,
                          radius: 11,
                          backgroundColor: current == '全部批次'
                              ? p.elevated
                              : p.track,
                        ),
                        title: Text(
                          '全部批次',
                          style: TextStyle(
                            fontWeight: current == '全部批次'
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: p.textPrimary,
                          ),
                        ),
                        onTap: () {
                          Haptics.tap();
                          Navigator.pop(ctx, '全部批次');
                        },
                      ),
                    for (final name in activeList)
                      Builder(
                        builder: (context) {
                          final selected = current == name;
                          final count = rows
                              .where((a) => a.batch == name && a.visible)
                              .length;
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            tileColor: selected ? p.track : null,
                            leading: IconBadge(
                              selected
                                  ? Icons.check_circle_rounded
                                  : Icons.calendar_month_outlined,
                              size: 36,
                              iconSize: 18,
                              radius: 11,
                              backgroundColor: selected ? p.elevated : p.track,
                            ),
                            title: Text(
                              name,
                              style: TextStyle(
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              '$count 条投递',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: '修改批次',
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 19,
                                color: p.textSecondary,
                              ),
                              onPressed: () async {
                                Haptics.tick();
                                final renamed = await renameBatch(
                                  ctx,
                                  sheetRef,
                                  name,
                                );
                                if (renamed != null &&
                                    selected &&
                                    ctx.mounted) {
                                  Navigator.pop(ctx, renamed);
                                }
                              },
                            ),
                            onTap: () {
                              Haptics.tap();
                              Navigator.pop(ctx, name);
                            },
                          );
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              PressScale(
                scale: 0.97,
                haptic: true,
                child: FilledButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('新增批次'),
                  onPressed: () async {
                    final created = await createBatch(ctx, sheetRef);
                    if (created != null && ctx.mounted) {
                      Navigator.pop(ctx, created);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  ),
);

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
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 4,
              ),
              tileColor: current == name ? p.track.withValues(alpha: 0.7) : null,
              leading: IconBadge(
                current == name
                    ? Icons.check_circle_rounded
                    : Icons.calendar_month_outlined,
                size: 36,
                iconSize: 18,
                radius: 11,
                backgroundColor: current == name ? p.elevated : p.track,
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
                      await renameBatch(context, ref, name);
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
                  if (past || all.where((n) => !archived.contains(n)).length > 1)
                    IconButton(
                      tooltip: '删除批次',
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 19,
                        color: p.danger.withValues(alpha: 0.85),
                      ),
                      onPressed: () async {
                        final count = rows
                            .where((a) => a.batch == name && a.visible)
                            .length;
                        if (count > 0) {
                          Haptics.error();
                          notice(context, '该批次下还有 $count 条投递，可先归档或修改名称');
                          return;
                        }
                        final ok = await confirmDialog(
                          context,
                          title: '删除批次',
                          message: '确定删除空批次「$name」吗？',
                          confirmLabel: '删除',
                          destructive: true,
                        );
                        if (!ok || !context.mounted) return;
                        final nextBatches = all
                            .where((b) => b != name)
                            .toList();
                        final nextArchived = archived
                            .where((b) => b != name)
                            .toList();
                        await store.put('batches', nextBatches);
                        await store.put('past', nextArchived);
                        if (opts['current'] == name && nextBatches.isNotEmpty) {
                          await store.put('current', nextBatches.first);
                        }
                        Haptics.warning();
                      },
                    ),
                ],
              ),
            ),
        ]),
      ],
      primary('＋ 新增批次', () async {
        final name = await createBatch(context, ref);
        if (name != null && context.mounted) Navigator.pop(context, name);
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
                              return ListTile(
                                key: ValueKey(s['name']),
                                leading: ReorderableDragStartListener(
                                  index: n,
                                  child: Icon(
                                    Icons.drag_indicator,
                                    color: p.textTertiary,
                                  ),
                                ),
                                title: Text(
                                  s['name'],
                                  style: TextStyle(
                                    color: s['off'] == true
                                        ? p.textTertiary
                                        : p.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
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
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 4,
          ),
          secondary: const IconBadge(
            Icons.pause_circle_outline,
            size: 36,
            iconSize: 18,
            radius: 11,
          ),
          title: Text(
            '停用状态',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14.5,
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
