import 'dart:async';

import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';

/// Luxury live-ticking countdown hero card for upcoming interviews or custom countdowns.
class LiveCountdownCard extends StatefulWidget {
  final CountdownItem item;
  final VoidCallback onTap;
  final VoidCallback? onEdit;

  const LiveCountdownCard({
    required this.item,
    required this.onTap,
    this.onEdit,
    super.key,
  });

  @override
  State<LiveCountdownCard> createState() => _LiveCountdownCardState();
}

class _LiveCountdownCardState extends State<LiveCountdownCard> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final diff = widget.item.targetAt.difference(_now);
    final isOngoing = diff.isNegative && diff.abs().inHours < 2;
    final isPast = diff.isNegative && !isOngoing;
    final isUrgent = !diff.isNegative && diff.inHours < 24;

    final totalSeconds = diff.isNegative ? 0 : diff.inSeconds;
    final days = totalSeconds ~/ 86400;
    final hours = (totalSeconds % 86400) ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    Widget digitBox(int value, String unit) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: p.track,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border, width: 0.75),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value.toString().padLeft(2, '0'),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                height: 1.05,
                letterSpacing: -0.6,
                color: p.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 3),
            Text(
              unit,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: p.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );

    final statusTag = isOngoing
        ? '正在进行'
        : isPast
        ? '已到期'
        : isUrgent
        ? '即将开始'
        : (widget.item.isCustom ? '自定义提醒' : '已预约');

    final badgeColor = isUrgent || isOngoing ? p.danger : p.accent;

    return PressScale(
      scale: 0.985,
      haptic: true,
      child: Glass(
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: widget.onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 14, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusBadge(statusTag, color: badgeColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        formatRelativeTime(widget.item.targetAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (widget.onEdit != null)
                      IconButton(
                        tooltip: '编辑倒计时',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 30,
                          height: 30,
                        ),
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 17,
                          color: p.textSecondary,
                        ),
                        onPressed: () {
                          Haptics.tick();
                          widget.onEdit!();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  widget.item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                    color: p.textPrimary,
                  ),
                ),
                if (widget.item.subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    widget.item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: p.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  spacing: 8,
                  children: [
                    if (days > 0) ...[
                      digitBox(days, '天'),
                      digitBox(hours, '时'),
                      digitBox(minutes, '分'),
                    ] else ...[
                      digitBox(hours, '时'),
                      digitBox(minutes, '分'),
                      digitBox(seconds, '秒'),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        radius: 20,
      ),
    );
  }
}

/// Compact row for additional upcoming interviews or custom countdowns.
class CountdownCompactTile extends StatelessWidget {
  final CountdownItem item;
  final VoidCallback onTap;

  const CountdownCompactTile({
    required this.item,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final accent = Color(item.colorValue);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: p.track,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: Icon(
          item.isCustom
              ? Icons.timer_outlined
              : Icons.event_available_rounded,
          color: p.textPrimary,
          size: 19,
        ),
      ),
      title: Text(
        item.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: p.textPrimary,
        ),
      ),
      subtitle: Text(
        [
          if (item.subtitle.isNotEmpty) item.subtitle,
          formatRelativeTime(item.targetAt),
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 12.5, color: p.textSecondary),
      ),
      trailing: StatusBadge(
        formatCountdownCompact(item.targetAt),
        color: accent,
      ),
      onTap: () {
        Haptics.tick();
        onTap();
      },
    );
  }
}

/// Modal bottom sheet to create or edit a custom countdown reminder.
Future<CustomCountdown?> showCountdownEditor(
  BuildContext context,
  WidgetRef ref, {
  CustomCountdown? existing,
}) => showModalBottomSheet<CustomCountdown>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (ctx) => _CountdownEditorSheet(existing: existing),
);

class _CountdownEditorSheet extends ConsumerStatefulWidget {
  final CustomCountdown? existing;
  const _CountdownEditorSheet({this.existing});

  @override
  ConsumerState<_CountdownEditorSheet> createState() =>
      _CountdownEditorSheetState();
}

class _CountdownEditorSheetState extends ConsumerState<_CountdownEditorSheet> {
  late final TextEditingController titleCtrl = TextEditingController(
    text: widget.existing?.title ?? '',
  );
  late final TextEditingController subCtrl = TextEditingController(
    text: widget.existing?.subtitle ?? '',
  );
  late DateTime targetAt =
      widget.existing?.targetAt ??
      DateTime.now()
          .add(const Duration(days: 1))
          .copyWith(hour: 14, minute: 0, second: 0, millisecond: 0);
  late int selectedColor = widget.existing?.colorValue ?? dopamineColors[4];
  bool addToCal = false;
  String? errorText;

  @override
  void dispose() {
    titleCtrl.dispose();
    subCtrl.dispose();
    super.dispose();
  }

  List<(String, DateTime)> _presets() {
    final now = DateTime.now();
    return [
      ('2小时后', now.add(const Duration(hours: 2))),
      ('明天 10:00', DateTime(now.year, now.month, now.day + 1, 10, 0)),
      ('明天 14:00', DateTime(now.year, now.month, now.day + 1, 14, 0)),
      ('3天后 10:00', DateTime(now.year, now.month, now.day + 3, 10, 0)),
    ];
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: targetAt.isBefore(now) ? now : targetAt,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365 * 2)),
      locale: const Locale('zh', 'CN'),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(targetAt),
    );
    if (time == null || !mounted) return;
    Haptics.tick();
    setState(() {
      targetAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final existing = widget.existing;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Color(selectedColor).withValues(alpha: 0.26),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.timer_outlined,
                      color: legibleInkOf(Color(selectedColor)),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      existing == null ? '自定义倒计时' : '编辑倒计时',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                  if (existing != null)
                    IconButton(
                      tooltip: '删除倒计时',
                      icon: Icon(Icons.delete_outline_rounded, color: p.danger),
                      onPressed: () async {
                        await ref
                            .read(countdowns.notifier)
                            .remove(existing.id);
                        Haptics.warning();
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                autofocus: existing == null,
                decoration: InputDecoration(
                  labelText: '提醒标题 *',
                  hintText: '如 腾讯二面、秋招网申截止',
                  errorText: errorText,
                  filled: true,
                  fillColor: p.track,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  floatingLabelStyle: TextStyle(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                  border: UnderlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (_) {
                  if (errorText != null) setState(() => errorText = null);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: subCtrl,
                decoration: InputDecoration(
                  labelText: '备注 / 公司与岗位（选填）',
                  hintText: '如 微信 · iOS 开发 · 腾讯会议',
                  filled: true,
                  fillColor: p.track,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  floatingLabelStyle: TextStyle(
                    color: p.textSecondary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                  border: UnderlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Glass(
                ListTile(
                  leading: Icon(
                    Icons.schedule_rounded,
                    color: legibleInkOf(Color(selectedColor)),
                  ),
                  title: Text(
                    '目标时间',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    '${targetAt.year}年${targetAt.month}月${targetAt.day}日 '
                    '${targetAt.hour.toString().padLeft(2, '0')}:'
                    '${targetAt.minute.toString().padLeft(2, '0')} · '
                    '${formatCountdownCompact(targetAt)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: p.textTertiary,
                  ),
                  onTap: _pickDateTime,
                ),
                radius: 14,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (label, dt) in _presets())
                    ActionChip(
                      label: Text(label, style: const TextStyle(fontSize: 12)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        Haptics.tick();
                        setState(() => targetAt = dt);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '点缀配色',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                children: [
                  for (final hex in dopamineColors)
                    PressScale(
                      scale: 0.88,
                      haptic: true,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => selectedColor = hex),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(hex),
                            border: Border.all(
                              color: selectedColor == hex
                                  ? p.textPrimary
                                  : Colors.transparent,
                              width: 2.2,
                            ),
                          ),
                          child: selectedColor == hex
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 18,
                                )
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
              if (!kIsWeb) ...[
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '同步添加到系统日历提醒',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: p.textPrimary,
                    ),
                  ),
                  value: addToCal,
                  onChanged: (v) {
                    Haptics.tap();
                    setState(() => addToCal = v);
                  },
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) {
                    Haptics.error();
                    setState(() => errorText = '请输入提醒标题');
                    return;
                  }
                  final item = existing != null
                      ? existing.copyWith(
                          title: title,
                          subtitle: subCtrl.text.trim(),
                          targetAt: targetAt,
                          colorValue: selectedColor,
                        )
                      : CustomCountdown(
                          id: 'cd_${DateTime.now().microsecondsSinceEpoch}',
                          title: title,
                          subtitle: subCtrl.text.trim(),
                          targetAt: targetAt,
                          colorValue: selectedColor,
                        );
                  if (existing == null) {
                    await ref.read(countdowns.notifier).add(item);
                  } else {
                    await ref.read(countdowns.notifier).update(item);
                  }
                  if (addToCal && !kIsWeb) {
                    try {
                      await Add2Calendar.addEvent2Cal(
                        Event(
                          title: item.title,
                          description: item.subtitle,
                          startDate: item.targetAt,
                          endDate: item.targetAt.add(const Duration(hours: 1)),
                        ),
                      );
                    } catch (_) {}
                  }
                  Haptics.success();
                  if (context.mounted) Navigator.pop(context, item);
                },
                child: Text(existing == null ? '创建倒计时' : '保存修改'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
