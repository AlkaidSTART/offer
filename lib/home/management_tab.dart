import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../details.dart';
import '../glass.dart';
import '../haptics.dart';
import '../model.dart';
import '../motion.dart';
import '../settings.dart';
import '../transfer.dart';
import 'record_card.dart';

class ManagementTab extends ConsumerWidget {
  final List<Application> list;
  final String batch;
  final List<String> groups;
  final List<String> activeBatches;
  final Widget batchButton;
  final void Function({Application? old, String? target}) onEdit;
  final ValueChanged<Application> onOpenTimeline;
  final ValueChanged<String> onBatchChanged;
  final VoidCallback onShowWelcome;

  const ManagementTab({
    super.key,
    required this.list,
    required this.batch,
    required this.groups,
    required this.activeBatches,
    required this.batchButton,
    required this.onEdit,
    required this.onOpenTimeline,
    required this.onBatchChanged,
    required this.onShowWelcome,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = paletteOf(context);
    final allRows = ref.watch(board);
    final archivedCount = allRows.where((a) => a.visible && a.archived).length;
    final trashCount = allRows
        .where((a) => !a.visible && a.remaining > 0)
        .length;
    final interviewCount = list.where((a) => a.stage == '面试中').length;
    final offerCount = list.where((a) => a.stage == 'Offer').length;
    final appliedCount = list.where((a) => a.stage != '待投递').length;
    final currentTheme = AppThemeMode.fromKey(
      ref.watch(settings.select((s) => s['theme'] as String?)),
    );

    Widget quickStat(String label, int val, {Color? valueColor}) => Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Haptics.tick();
          pushPage(context, Stats(batch));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              AnimatedNumber(
                val,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: valueColor ?? p.textPrimary,
                  height: 1.1,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: p.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return ListView(
      key: const PageStorageKey('manage'),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 118),
      children: [
        heading('我的', subtitle: '求职配置与数据管理', action: batchButton),
        Glass(
          IntrinsicHeight(
            child: Row(
              children: [
                quickStat('已投递', appliedCount),
                VerticalDivider(
                  width: 1,
                  thickness: 0.8,
                  indent: 14,
                  endIndent: 14,
                  color: p.divider,
                ),
                quickStat('面试中', interviewCount),
                VerticalDivider(
                  width: 1,
                  thickness: 0.8,
                  indent: 14,
                  endIndent: 14,
                  color: p.divider,
                ),
                quickStat('Offer', offerCount),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          spacing: 10,
          children: [
            for (final add in [true, false])
              Expanded(
                child: PressScale(
                  scale: 0.96,
                  haptic: true,
                  child: Glass(
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () async {
                        if (add || list.isEmpty) {
                          onEdit();
                          return;
                        }
                        final a = await showModalBottomSheet<Application>(
                          context: context,
                          showDragHandle: true,
                          builder: (c) => SafeArea(
                            child: ListView.builder(
                              shrinkWrap: true,
                              itemCount: list.length,
                              itemBuilder: (context, index) {
                                final a = list[index];
                                return ListTile(
                                  leading: Logo(a.company),
                                  title: Text(
                                    a.company,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(a.role),
                                  trailing: StatusBadge(
                                    a.status,
                                    color: stageColorOf(p, a.stage),
                                  ),
                                  onTap: () => Navigator.pop(c, a),
                                );
                              },
                            ),
                          ),
                        );
                        if (a != null) onEdit(old: a);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 8,
                          children: [
                            Icon(
                              add
                                  ? Icons.add_circle_rounded
                                  : Icons.update_rounded,
                              color: add ? p.primaryFg : p.accent,
                              size: 23,
                            ),
                            Text(
                              add ? '新增投递' : '更新进度',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: add ? p.primaryFg : p.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    color: add ? p.primaryBg : null,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        PressScale(
          scale: 0.98,
          haptic: true,
          child: Glass(
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                Haptics.tap();
                onEdit(target: '面试中');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.event_available_rounded,
                      color: p.accent,
                      size: 21,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '新增面试安排',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        section('最近更新', dotColor: p.stageInterview),
        group([
          if (list.isEmpty)
            ListTile(
              title: Text('暂无记录', style: TextStyle(color: p.textSecondary)),
            ),
          for (final a in list.take(3))
            ApplicationRecordTile(
              application: a,
              manage: true,
              onEdit: () => onEdit(old: a),
              onOpenTimeline: () => onOpenTimeline(a),
            ),
        ]),
        section('求职配置', dotColor: p.dopamineBlue),
        group([
          setting(
            Icons.layers_outlined,
            '求职批次',
            batch,
            () async {
              final chosen = await pushPage<String>(
                context,
                BatchesPage(batch),
              );
              final next =
                  chosen ??
                  (activeBatches.contains(batch) || batch == '全部批次'
                      ? batch
                      : activeBatches.first);
              onBatchChanged(next);
            },
            iconColor: p.dopamineBlue,
          ),
          setting(
            Icons.view_kanban_outlined,
            '看板与状态',
            '${groups.length} 列',
            () => pushPage(context, const BoardSettings()),
            iconColor: p.dopamineLavender,
          ),
        ]),
        section('数据与回顾', dotColor: p.dopamineSage),
        group([
          setting(
            Icons.bar_chart_rounded,
            '求职统计',
            '',
            () => pushPage(context, Stats(batch)),
            iconColor: p.dopamineSage,
          ),
          setting(
            Icons.swap_vert_rounded,
            '数据导入与导出',
            'JSON / CSV',
            () => pushPage(context, const TransferPage()),
            iconColor: p.dopamineBlue,
          ),
          setting(
            Icons.archive_outlined,
            '已归档投递',
            archivedCount > 0 ? '$archivedCount' : '',
            () => pushPage(context, const ArchivePage()),
            iconColor: p.dopamineButter,
          ),
          setting(
            Icons.delete_outline_rounded,
            '回收站',
            trashCount > 0 ? '$trashCount' : '',
            () => pushPage(context, const ArchivePage(trash: true)),
            iconColor: p.dopamineRose,
          ),
        ]),
        section('偏好与帮助', dotColor: p.dopamineButter),
        group([
          setting(
            Icons.palette_outlined,
            '外观主题',
            currentTheme.label,
            () async {
              final chosen = await pickThemeMode(context, currentTheme);
              if (chosen != null) {
                Haptics.success();
                ref.read(settings.notifier).put('theme', chosen.key);
              }
            },
            iconColor: p.dopamineRose,
          ),
          SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 2,
            ),
            secondary: Icon(
              Icons.vibration_rounded,
              color: p.textSecondary,
              size: 20,
            ),
            title: Text(
              '触觉震动',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 15,
                color: p.textPrimary,
              ),
            ),
            value: ref.watch(settings.select((s) => s['haptics'] != false)),
            onChanged: (v) {
              Haptics.enabled = v;
              ref.read(settings.notifier).put('haptics', v);
              if (v) Haptics.success();
            },
          ),
          setting(Icons.waving_hand_outlined, '使用引导', '', onShowWelcome),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Center(
            child: Text(
              '本地存储 · 无需注册 · 无广告',
              style: TextStyle(
                fontSize: 12,
                color: p.textTertiary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
