import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'model.dart';
import 'glass.dart';
import 'haptics.dart';
import 'motion.dart';

class BatchesPage extends ConsumerWidget {
  final String current;
  const BatchesPage(this.current, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opts = ref.watch(settings),
        all = batchNames(opts),
        rows = ref.watch(board);
    final archived = List<String>.from(opts['past'] ?? ['2026 秋招']);
    final store = ref.read(settings.notifier);
    return PageBody('求职批次', [
      for (final past in [false, true]) ...[
        section(past ? '已归档' : '进行中'),
        group([
          for (final name in all.where((n) => archived.contains(n) == past))
            ListTile(
              tileColor: current == name ? mint.withValues(alpha: .32) : null,
              leading: Icon(
                current == name
                    ? Icons.check_circle
                    : Icons.calendar_month_outlined,
                color: const Color(0xff499c82),
              ),
              title: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${rows.where((a) => a.batch == name && a.visible).length} 条记录',
              ),
              onTap: () => Navigator.pop(context, name),
              trailing: IconButton(
                tooltip: past ? '恢复批次' : '归档批次',
                icon: Icon(
                  past ? Icons.unarchive_outlined : Icons.archive_outlined,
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
    ]);
  }
}

const palette = [
  0xffe88b84,
  0xffffba73,
  0xfff3ca61,
  0xff88cc87,
  0xff54c4ad,
  0xff58b9ec,
  0xffb4a0ee,
  0xff9964ea,
  0xffed93bc,
];

class BoardSettings extends ConsumerStatefulWidget {
  const BoardSettings({super.key});
  @override
  ConsumerState<BoardSettings> createState() => _BoardSettingsState();
}

class _BoardSettingsState extends ConsumerState<BoardSettings> {
  String expanded = '面试中';
  @override
  Widget build(BuildContext context) {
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
                      child: const Icon(Icons.drag_indicator),
                    ),
                    title: Row(
                      children: [
                        CircleAvatar(
                          radius: 6,
                          backgroundColor: Color(
                            const {
                                  '待投递': 0xff419df5,
                                  '已投递': 0xff74bd57,
                                  '笔试': 0xffebb746,
                                  '面试中': 0xff9268df,
                                  'Offer': 0xffee90b9,
                                  '已结束': 0xff9f9fa8,
                                }[name] ??
                                0xff57b8a0,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    trailing: AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: const Icon(Icons.expand_more),
                    ),
                    onTap: () {
                      Haptics.tap();
                      setState(() => expanded = open ? '' : name);
                    },
                  ),
                  Collapsible(
                    open: open,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 10, 12),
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
                                  child: const Icon(Icons.drag_indicator),
                                ),
                                title: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 6,
                                      backgroundColor: Color(
                                        palette[s['color']],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(s['name'])),
                                  ],
                                ),
                                subtitle: s['off'] == true
                                    ? const Text('已停用')
                                    : null,
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => pushPage(
                                  context,
                                  StatusEditor(name, index: index),
                                ),
                              );
                            },
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: pill(
                              '＋ 添加状态',
                              () => pushPage(context, StatusEditor(name)),
                              selected: true,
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
    ]);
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
      : items[widget.index!];
  @override
  Widget build(BuildContext context) {
    final name = item['name'] as String;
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
        child: Glass(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 9,
                  backgroundColor: Color(palette[item['color']]),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    name.isEmpty ? '新状态' : name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          radius: 38,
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
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '颜色',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
              gap,
              Wrap(
                spacing: 6,
                runSpacing: 8,
                children: [
                  for (final (i, color) in palette.indexed)
                    PressScale(
                      scale: 0.88,
                      haptic: true,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => item['color'] = i),
                        child: AnimatedScale(
                          scale: item['color'] == i ? 1.16 : 1.0,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutBack,
                          child: CircleAvatar(
                            radius: 15,
                            backgroundColor: Color(color),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              transitionBuilder: (child, anim) =>
                                  ScaleTransition(scale: anim, child: child),
                              child: item['color'] == i
                                  ? const Icon(
                                      Icons.check,
                                      key: ValueKey('checked'),
                                      color: Colors.white,
                                      size: 18,
                                    )
                                  : const SizedBox.shrink(
                                      key: ValueKey('empty'),
                                    ),
                            ),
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
          title: const Text('停用状态'),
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
                if (items.any(
                  (e) =>
                      e != item &&
                      e['name'] == name &&
                      e['group'] == item['group'],
                )) {
                  Haptics.error();
                  notice(context, '此分组已有同名状态');
                  return;
                }
                if (widget.index == null) items.add(item);
                await ref.read(settings.notifier).put('statuses', items);
                Haptics.success();
                if (context.mounted) Navigator.pop(context);
              },
      ),
    ]);
  }
}
