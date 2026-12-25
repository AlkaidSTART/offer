import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../countdown.dart';
import '../glass.dart';
import '../haptics.dart';
import '../model.dart';
import '../motion.dart';

class ApplicationRecordTile extends StatelessWidget {
  final Application application;
  final bool manage;
  final VoidCallback onEdit;
  final VoidCallback onOpenTimeline;

  const ApplicationRecordTile({
    super.key,
    required this.application,
    this.manage = false,
    required this.onEdit,
    required this.onOpenTimeline,
  });

  @override
  Widget build(BuildContext context) {
    final a = application;
    final p = paletteOf(context);
    final rawColorIndex = int.tryParse(a.events.first['color'] ?? '');
    final badgeColor = rawColorIndex != null
        ? statusColorFromIndex(p, rawColorIndex, a.stage)
        : stageColorOf(p, a.stage);
    final wait = a.waitingDays;
    final staleWait = wait != null && wait >= 7;
    final timeLabel = a.isUpcomingInterview && a.scheduledAt != null
        ? formatRelativeTime(a.scheduledAt!)
        : (staleWait ? '等待 $wait 天' : a.time);
    final meta = [a.role, a.city].where((s) => s.isNotEmpty).join(' · ');

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
      leading: Logo(a.company, source: logoSourceFor(a)),
      title: Row(
        children: [
          Flexible(
            child: Text(
              a.company,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
          ),
          if (!manage && a.jobType.isNotEmpty) ...[
            const SizedBox(width: 6),
            MiniTag(a.jobType),
          ],
        ],
      ),
      subtitle: meta.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: p.textSecondary),
              ),
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth:
                  MediaQuery.sizeOf(context).width * (manage ? 0.30 : 0.28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusBadge(a.status, color: badgeColor),
                if (!manage)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      timeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: (staleWait || a.isUpcomingInterview)
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: a.isUpcomingInterview
                            ? p.stageInterview
                            : (staleWait ? p.warning : p.textTertiary),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (!manage) ...[
            const SizedBox(width: 2),
            IconButton(
              tooltip: '编辑',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              padding: EdgeInsets.zero,
              icon: Icon(Icons.edit_outlined, size: 17, color: p.textTertiary),
              onPressed: () {
                Haptics.tick();
                onEdit();
              },
            ),
          ],
        ],
      ),
      onTap: () {
        Haptics.tick();
        if (manage) {
          onEdit();
          return;
        }
        onOpenTimeline();
      },
    );
  }
}

class DraggableApplicationCard extends StatelessWidget {
  final Application application;
  final ValueNotifier<bool> dragging;
  final VoidCallback onEdit;
  final VoidCallback onOpenTimeline;

  const DraggableApplicationCard({
    super.key,
    required this.application,
    required this.dragging,
    required this.onEdit,
    required this.onOpenTimeline,
  });

  @override
  Widget build(BuildContext context) {
    final a = application;
    final card = ApplicationRecordTile(
      application: a,
      onEdit: onEdit,
      onOpenTimeline: onOpenTimeline,
    );
    return LongPressDraggable<Application>(
      data: a,
      onDragStarted: () {
        Haptics.impact();
        dragging.value = true;
      },
      onDragEnd: (_) => dragging.value = false,
      feedback: Material(
        color: Colors.transparent,
        child:
            Glass(
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 10,
                  children: [
                    Logo(a.company, source: logoSourceFor(a), size: 36),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          a.company,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: paletteOf(context).textPrimary,
                          ),
                        ),
                        if (a.role.isNotEmpty)
                          Text(
                            a.role,
                            style: TextStyle(
                              fontSize: 12,
                              color: paletteOf(context).textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              blur: true,
            ).animate().scale(
              begin: const Offset(0.95, 0.95),
              end: const Offset(1.03, 1.03),
              duration: 180.ms,
              curve: Curves.easeOutBack,
            ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: card),
      child: card,
    );
  }
}

class FocusBanner extends ConsumerWidget {
  final List<Application> all;
  final ValueChanged<Application> onOpenTimeline;

  const FocusBanner({
    super.key,
    required this.all,
    required this.onOpenTimeline,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = paletteOf(context);
    final upcoming = collectUpcomingCountdowns(all, ref.watch(countdowns));
    if (upcoming.isNotEmpty) {
      final next = upcoming.first;
      final accent = Color(next.colorValue);
      final rel = formatRelativeTime(next.targetAt);
      final remain = formatCountdownCompact(next.targetAt);
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: PressScale(
          scale: 0.985,
          haptic: true,
          child: Glass(
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                if (next.application != null) {
                  onOpenTimeline(next.application!);
                } else if (next.custom != null) {
                  showCountdownEditor(context, ref, existing: next.custom);
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    IconBadge(
                      next.isCustom
                          ? Icons.timer_outlined
                          : Icons.event_available_rounded,
                      size: 38,
                      iconSize: 19,
                      radius: 12,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            next.subtitle.isEmpty
                                ? next.title
                                : '${next.subtitle} · ${next.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '下一场安排 · $rel',
                            maxLines: 1,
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
                    StatusBadge(remain, color: accent),
                  ],
                ),
              ),
            ),
            radius: 18,
          ),
        ),
      );
    }

    final stale = all.where((a) => (a.waitingDays ?? 0) >= 7).toList();
    if (stale.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: PressScale(
          scale: 0.985,
          haptic: true,
          child: Glass(
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => onOpenTimeline(stale.first),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    const IconBadge(
                      Icons.schedule_rounded,
                      size: 36,
                      iconSize: 18,
                      radius: 11,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${stale.length} 条投递已等待 ≥ 7 天',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '点此查看并跟进最新进度',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge('待跟进', color: p.warning),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: p.textTertiary,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
            radius: 18,
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}
