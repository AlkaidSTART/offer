import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../countdown.dart';
import '../glass.dart';
import '../haptics.dart';
import '../model.dart';
import '../motion.dart';
import '../update_widgets.dart';
import 'record_card.dart';

const _overviewRecentOpenKey = 'ui.overview.recentOpen';

class OverviewTab extends ConsumerStatefulWidget {
  final List<Application> all;
  final Widget batchButton;
  final ValueChanged<int> onSelectTab;
  final void Function({Application? old, String? target}) onEdit;
  final ValueChanged<Application> onOpenTimeline;

  const OverviewTab({
    super.key,
    required this.all,
    required this.batchButton,
    required this.onSelectTab,
    required this.onEdit,
    required this.onOpenTimeline,
  });

  @override
  ConsumerState<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends ConsumerState<OverviewTab> {
  late bool _recentOpen =
      ref.read(storage)?.getBool(_overviewRecentOpenKey) ?? true;

  void _toggleRecent() {
    Haptics.tap();
    final next = !_recentOpen;
    setState(() => _recentOpen = next);
    ref.read(storage)?.setBool(_overviewRecentOpenKey, next);
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final all = widget.all;
    final recent = all.take(3).toList(growable: false);
    final delivered = all.where((a) => a.stage != '待投递').length;
    final interviews = all.where((a) => a.stage.startsWith('面试')).length;
    final offers = all.where((a) => a.stage == 'Offer').length;
    final upcoming = collectUpcomingCountdowns(all, ref.watch(countdowns));

    Widget metric(int value, String label, Color dot) => Expanded(
      child: PressScale(
        scale: 0.96,
        haptic: true,
        child: Glass(
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => widget.onSelectTab(1),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: dot,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AnimatedNumber(
                    value,
                    style: TextStyle(
                      fontSize: 28,
                      height: 1.05,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.9,
                      color: p.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          radius: 18,
        ),
      ),
    );

    return ListView(
      key: const PageStorageKey('dashboard'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        heading('概览', action: widget.batchButton),
        const UpdateBanner(),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Row(
            spacing: 10,
            children: [
              metric(delivered, '已投递', p.stageApplied),
              metric(interviews, '面试中', p.stageInterview),
              metric(offers, 'Offer', p.stageOffer),
            ],
          ),
        ).enter(index: 0),
        section(
          '面试倒计时',
          trailing: pill(
            '自定义',
            () => showCountdownEditor(context, ref),
            icon: Icons.add_rounded,
          ),
        ),
        if (upcoming.isNotEmpty) ...[
          LiveCountdownCard(
            item: upcoming.first,
            onTap: () {
              final first = upcoming.first;
              if (first.application != null) {
                widget.onOpenTimeline(first.application!);
              } else if (first.custom != null) {
                showCountdownEditor(context, ref, existing: first.custom);
              }
            },
            onEdit: upcoming.first.custom != null
                ? () => showCountdownEditor(
                    context,
                    ref,
                    existing: upcoming.first.custom,
                  )
                : null,
          ).enter(index: 1),
          if (upcoming.length > 1) ...[
            const SizedBox(height: 10),
            group([
              for (final item in upcoming.skip(1).take(3))
                CountdownCompactTile(
                  item: item,
                  onTap: () {
                    if (item.application != null) {
                      widget.onOpenTimeline(item.application!);
                    } else if (item.custom != null) {
                      showCountdownEditor(context, ref, existing: item.custom);
                    }
                  },
                ),
            ]).enter(index: 2),
          ],
        ] else
          Glass(
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
              child: Row(
                children: [
                  const IconBadge(
                    Icons.timer_outlined,
                    size: 40,
                    iconSize: 20,
                    radius: 12,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '暂无进行中的倒计时',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '预约面试或创建自定义提醒，实时倒数不遗漏',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  pill(
                    '新建',
                    () => showCountdownEditor(context, ref),
                    selected: true,
                  ),
                ],
              ),
            ),
            radius: 18,
          ).enter(index: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 18, 0, 4),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  key: const ValueKey('overview-recent-toggle'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: _toggleRecent,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '最近申请',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                            color: p.textSecondary,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        IosDisclosureChevron(
                          open: _recentOpen,
                          color: p.textTertiary,
                          size: 18,
                        ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: ScaleTransition(
                              scale: Tween<double>(
                                begin: 0.86,
                                end: 1.0,
                              ).animate(anim),
                              child: child,
                            ),
                          ),
                          child: !_recentOpen && recent.isNotEmpty
                              ? Padding(
                                  key: const ValueKey('collapsed-count'),
                                  padding: const EdgeInsets.only(left: 6),
                                  child: MiniTag('${recent.length} 条'),
                                )
                              : const SizedBox.shrink(
                                  key: ValueKey('expanded-empty'),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => widget.onSelectTab(1),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text('全部', style: TextStyle(color: p.textSecondary)),
              ),
            ],
          ),
        ),
        IosCollapsible(
          open: _recentOpen,
          child: recent.isEmpty
              ? Glass(
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Text(
                      '添加第一条申请，开始整理求职进度。',
                      style: TextStyle(color: p.textSecondary),
                    ),
                  ),
                )
              : group([
                  for (final a in recent)
                    ApplicationRecordTile(
                      application: a,
                      onEdit: () => widget.onEdit(old: a),
                      onOpenTimeline: () => widget.onOpenTimeline(a),
                    ),
                ]),
        ).enter(index: 3),
      ],
    );
  }
}
