import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../countdown.dart';
import '../glass.dart';
import '../haptics.dart';
import '../model.dart';
import '../motion.dart';
import 'record_card.dart';

class OverviewTab extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final p = paletteOf(context);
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
            borderRadius: BorderRadius.circular(16),
            onTap: () => onSelectTab(1),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 13, 13, 13),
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
                  const SizedBox(height: 8),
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
          radius: 16,
        ),
      ),
    );

    Widget quickActionTile({
      required IconData icon,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
    }) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: p.track,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: p.textPrimary, size: 19),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: p.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: p.textSecondary, fontSize: 12),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: p.textTertiary),
      onTap: () {
        Haptics.tick();
        onTap();
      },
    );

    return ListView(
      key: const PageStorageKey('dashboard'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        heading('概览', action: batchButton),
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
                onOpenTimeline(first.application!);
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
                      onOpenTimeline(item.application!);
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
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.track,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.timer_outlined,
                      color: p.textPrimary,
                      size: 20,
                    ),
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
        section('接下来'),
        group([
          quickActionTile(
            icon: Icons.edit_note_rounded,
            title: '记录一次投递',
            subtitle: '快速归档新公司与岗位进度',
            onTap: () => onEdit(),
          ),
          quickActionTile(
            icon: Icons.event_available_rounded,
            title: '新增面试安排',
            subtitle: '直接设定面试轮次与倒计时',
            onTap: () => onEdit(target: '面试中'),
          ),
          quickActionTile(
            icon: Icons.list_alt_rounded,
            title: '查看所有申请',
            subtitle: '按阶段浏览、搜索与拖拽推进',
            onTap: () => onSelectTab(1),
          ),
        ]).enter(index: 2),
        section(
          '最近申请',
          trailing: TextButton(
            onPressed: () => onSelectTab(1),
            child: Text('全部', style: TextStyle(color: p.textSecondary)),
          ),
        ),
        if (all.isEmpty)
          Glass(
            Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                '添加第一条申请，开始整理求职进度。',
                style: TextStyle(color: p.textSecondary),
              ),
            ),
          )
        else
          group([
            for (final a in all.take(3))
              ApplicationRecordTile(
                application: a,
                onEdit: () => onEdit(old: a),
                onOpenTimeline: () => onOpenTimeline(a),
              ),
          ]).enter(index: 3),
      ],
    );
  }
}
