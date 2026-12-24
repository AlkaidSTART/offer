import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../discovery.dart';
import '../glass.dart';
import '../haptics.dart';
import '../model.dart';
import '../motion.dart';
import 'basic_info_edit_page.dart';

class Timeline extends ConsumerStatefulWidget {
  final Application a;
  const Timeline(this.a, {super.key});
  @override
  ConsumerState<Timeline> createState() => _TimelineState();
}

class _TimelineState extends ConsumerState<Timeline> {
  late Application current = widget.a;

  Future<void> editBasics() async {
    final updated = await pushPage<Application>(
      context,
      BasicInfoEditPage(current),
    );
    if (!mounted || updated == null) return;
    setState(() => current = updated);
    notice(context, '已更新基本信息');
  }

  Future<void> editCompanyColor() async {
    final opts = ref.read(settings);
    final savedColors = opts['companyColors'];
    final hasCustom =
        savedColors is Map && savedColors.containsKey(current.company);
    final currentColor = companyColorFor(current.company, opts).toARGB32();
    final picked = await pickCompanyColor(
      context,
      current.company,
      currentColor,
      showReset: hasCustom,
      onReset: () async {
        final colors = Map<String, dynamic>.from(opts['companyColors'] ?? {});
        colors.remove(current.company);
        await ref.read(settings.notifier).put('companyColors', colors);
      },
    );
    if (picked == null) return;
    final colors = Map<String, dynamic>.from(opts['companyColors'] ?? {});
    colors[current.company] = picked;
    await ref.read(settings.notifier).put('companyColors', colors);
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final a = current;
    final latestScheduled = a.scheduledAt;

    return PageBody('投递详情', [
      identity(
        a.company,
        a.role,
        [a.city, a.batch, a.jobType].where((v) => v.isNotEmpty).join(' · '),
        onAvatarTap: editCompanyColor,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: '编辑基本信息',
              icon: Icon(Icons.edit_outlined, color: p.textSecondary, size: 21),
              onPressed: () {
                Haptics.tick();
                editBasics();
              },
            ),
          ],
        ),
      ),
      if (latestScheduled != null) ...[
        gap,
        Glass(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 3.5, color: p.stageInterview),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.event_outlined,
                          color: p.stageInterview,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                a.status,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${formatRelativeTime(latestScheduled)} · 改期请手动更新系统日历',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textSecondary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        pill(
                          '加日历',
                          () async {
                            if (kIsWeb) {
                              notice(context, '请在 Android 或 iOS 客户端添加日程');
                              return;
                            }
                            try {
                              await Add2Calendar.addEvent2Cal(
                                Event(
                                  title: '${a.company} ${a.role} ${a.status}',
                                  startDate: latestScheduled,
                                  endDate: latestScheduled.add(
                                    const Duration(hours: 1),
                                  ),
                                ),
                              );
                              Haptics.success();
                            } catch (_) {
                              Haptics.error();
                              if (context.mounted) {
                                notice(context, '无法打开系统日历，面试记录已保留');
                              }
                            }
                          },
                          selected: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      section(
        '投递时间线',
        dotColor: stageColorOf(p, a.stage),
        trailing: MiniTag('${a.events.length} 条节点'),
      ),
      group([
        for (final (i, e) in a.events.indexed)
          Builder(
            builder: (context) {
              final nodeStage = e['stage'] ?? a.stage;
              final nodeColor = statusColorFromIndex(
                p,
                int.tryParse(e['color'] ?? ''),
                nodeStage,
              );
              final note = (e['note'] ?? '').trim();
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 22,
                      child: Column(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            margin: const EdgeInsets.only(top: 5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == 0 ? nodeColor : p.cardTop,
                              border: Border.all(
                                color: nodeColor,
                                width: i == 0 ? 2 : 2.2,
                              ),
                            ),
                          ),
                          if (i != a.events.length - 1)
                            Container(
                              width: 2,
                              height: note.isNotEmpty ? 46 : 26,
                              margin: const EdgeInsets.only(top: 4),
                              color: nodeColor.withValues(alpha: 0.30),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                e['status'] ?? '',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: i == 0
                                      ? p.textPrimary
                                      : p.textSecondary,
                                ),
                              ),
                              if (i == 0)
                                MiniTag(
                                  '当前',
                                  fg: nodeColor,
                                  bg: nodeColor.withValues(alpha: 0.12),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            e['time'] ?? '',
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textTertiary,
                            ),
                          ),
                          if (note.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(top: 6),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: p.track,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                note,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: p.textPrimary,
                                  height: 1.4,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (a.events.length > 1)
                      IconButton(
                        tooltip: '删除此节点',
                        icon: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: p.textTertiary,
                        ),
                        onPressed: () async {
                          final ok = await confirmDialog(
                            context,
                            title: '删除时间线节点',
                            message: '确定删除「${e['status']}」这条记录吗？',
                            confirmLabel: '删除',
                            destructive: true,
                          );
                          if (!ok || !mounted) return;
                          final next = a.removeEventAt(i);
                          await ref.read(board.notifier).save(next, a);
                          setState(() => current = next);
                          Haptics.warning();
                        },
                      ),
                  ],
                ),
              ).enterHorizontal(index: i);
            },
          ),
      ]),
      gap,
      group([
        setting(
          Icons.description_outlined,
          '岗位快照',
          (a.info['link'] ?? '').isNotEmpty ? '含原链接' : '',
          () => pushPage(context, SnapshotPage(a)),
        ),
        setting(
          Icons.edit_note_rounded,
          '编辑基本信息',
          '',
          editBasics,
        ),
      ]),
      const SizedBox(height: 22),
      PressScale(
        scale: 0.97,
        haptic: true,
        child: FilledButton.icon(
          icon: const Icon(Icons.update_rounded, size: 20),
          onPressed: () => Navigator.pop(context, ('edit', a)),
          label: const Text('更新进度'),
        ),
      ),
      const SizedBox(height: 10),
      Row(
        spacing: 10,
        children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.archive_outlined, size: 18),
              label: const Text('归档投递'),
              onPressed: () async {
                Haptics.warning();
                final archived = a.toggleArchive();
                await ref.read(board.notifier).save(archived, a);
                if (context.mounted) {
                  Navigator.pop(context, ('archived', archived));
                }
              },
            ),
          ),
          Expanded(
            child: OutlinedButton.icon(
              icon: Icon(Icons.delete_outline, size: 18, color: p.danger),
              label: Text('移入回收站', style: TextStyle(color: p.danger)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: p.danger.withValues(alpha: 0.35)),
              ),
              onPressed: () async {
                Haptics.warning();
                final trashed = a.recycle();
                await ref.read(board.notifier).save(trashed, a);
                if (context.mounted) {
                  Navigator.pop(context, ('trashed', trashed));
                }
              },
            ),
          ),
        ],
      ),
    ]);
  }
}
