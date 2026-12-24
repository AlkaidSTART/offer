import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../glass.dart';
import '../haptics.dart';
import '../model.dart';
import '../motion.dart';
import 'record_card.dart';

class ApplicationsTab extends ConsumerWidget {
  final List<Application> all;
  final String searchQuery;
  final String stage;
  final String boardType;
  final Set<String> closed;
  final List<String> groups;
  final ValueNotifier<bool> dragging;
  final Widget batchButton;
  final Widget searchField;
  final ValueChanged<String> onStageChanged;
  final ValueChanged<String> onBoardTypeChanged;
  final ValueChanged<String> onToggleClosed;
  final void Function({Application? old, String? target}) onEdit;
  final ValueChanged<Application> onOpenTimeline;
  final ValueChanged<int> onSelectTab;

  const ApplicationsTab({
    super.key,
    required this.all,
    required this.searchQuery,
    required this.stage,
    required this.boardType,
    required this.closed,
    required this.groups,
    required this.dragging,
    required this.batchButton,
    required this.searchField,
    required this.onStageChanged,
    required this.onBoardTypeChanged,
    required this.onToggleClosed,
    required this.onEdit,
    required this.onOpenTimeline,
    required this.onSelectTab,
  });

  Iterable<Widget> _stageRows(
    BuildContext context,
    String name,
    List<Application> rows,
  ) sync* {
    final open = !closed.contains(name);
    Widget card(Application a) => DraggableApplicationCard(
      application: a,
      dragging: dragging,
      onEdit: () => onEdit(old: a),
      onOpenTimeline: () => onOpenTimeline(a),
    );
    // Keep the size animation for short groups without laying out long lists.
    if (rows.length <= 8) {
      yield SliverToBoxAdapter(
        key: ValueKey(name),
        child: Collapsible(
          open: open,
          child: open ? group(rows.map(card).toList()) : const SizedBox.shrink(),
        ),
      );
    } else if (open) {
      yield DecoratedSliver(
        key: ValueKey(name),
        decoration: glassDecoration(context),
        sliver: SliverList.builder(
          itemCount: rows.length,
          itemBuilder: (context, index) => Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                if (index > 0)
                  Divider(
                    indent: 68,
                    endIndent: 16,
                    height: 1,
                    thickness: 0.7,
                    color: paletteOf(context).divider,
                  ),
                card(rows[index]),
              ],
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = paletteOf(context);
    final q = searchQuery.toLowerCase().trim();
    final byStage = <String, List<Application>>{};
    final companies = <String>{};
    var total = 0;
    for (final a in all) {
      if (boardType != '全部类型' && a.jobType != boardType) continue;
      if (q.isNotEmpty && !(a.company + a.role).toLowerCase().contains(q)) {
        continue;
      }
      (byStage[a.stage] ??= []).add(a);
      companies.add(a.company);
      total++;
    }
    int count(String s) => s == '全部' ? total : byStage[s]?.length ?? 0;
    final order = [
      '全部',
      ...(ref.read(settings)['groups'] == null
          ? <String>['面试中', '笔试', 'Offer', '已投递', '待投递', '已结束']
          : groups),
    ];
    final availableTypes = all
        .map((a) => a.jobType)
        .where((t) => t.isNotEmpty)
        .toSet();
    final showFocus = q.isEmpty && stage == '全部';

    return CustomScrollView(
      key: const PageStorageKey('board'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 128),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverList.list(
                children: [
                  heading(
                    '我的投递',
                    subtitle: '${companies.length} 家公司 · $total 条记录',
                    action: batchButton,
                  ),
                  searchField,
                  if (showFocus)
                    FocusBanner(all: all, onOpenTimeline: onOpenTimeline),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        spacing: 8,
                        children: [
                          for (final s in order)
                            if (s == '全部' || count(s) > 0 || s == stage)
                              pill(
                                '$s ${count(s)}',
                                () => onStageChanged(s),
                                selected: s == stage,
                                dotColor: s == '全部' ? null : stageColorOf(p, s),
                              ),
                          if (availableTypes.length > 1 ||
                              boardType != '全部类型')
                            pill(
                              boardType,
                              () async {
                                final picked = await choose(
                                  context,
                                  '按招聘类型筛选',
                                  ['全部类型', '校招', '实习', '社招'],
                                  boardType,
                                );
                                if (picked != null) {
                                  onBoardTypeChanged(picked);
                                }
                              },
                              selected: boardType != '全部类型',
                              icon: Icons.expand_more_rounded,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              for (final s in order.skip(1))
                if ((stage == '全部' || stage == s) && count(s) > 0) ...[
                  SliverToBoxAdapter(
                    child: section(
                      '$s ${count(s)}',
                      dotColor: stageColorOf(p, s),
                      open: !closed.contains(s),
                      onTap: () {
                        Haptics.tap();
                        onToggleClosed(s);
                      },
                    ),
                  ),
                  ..._stageRows(context, s, byStage[s]!),
                ],
              if (count(stage) == 0)
                SliverList.list(
                  children: [
                    heroArt(
                      q.isEmpty
                          ? Icons.rocket_launch_outlined
                          : Icons.search_off_rounded,
                    ),
                    Center(
                      child: Text(
                        q.isEmpty ? '还没有投递记录' : '没有匹配的岗位',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: Text(
                        q.isEmpty ? '记下第一条投递，轻松跟进每一轮面试' : '试试清空搜索词或切换求职批次',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      icon: const Icon(Icons.add_rounded, size: 20),
                      onPressed: () {
                        Haptics.tap();
                        onEdit();
                      },
                      label: const Text('新增投递'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      icon: const Icon(
                        Icons.event_available_outlined,
                        size: 19,
                      ),
                      onPressed: () {
                        Haptics.tap();
                        onEdit(target: '面试中');
                      },
                      label: const Text('新增面试安排'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.explore_outlined, size: 19),
                      onPressed: () {
                        Haptics.tick();
                        onSelectTab(2);
                      },
                      label: const Text('去发现岗位'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
