import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';
import 'notifications.dart';

/// Requests OS permission and enables local push reminders, syncing all upcoming events.
Future<bool> enableLocalPush(BuildContext context, WidgetRef ref) async {
  final service = ref.read(notificationServiceProvider);
  final granted = await service.requestPermission();
  if (!granted) {
    Haptics.error();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('未获得系统通知权限，请在系统设置中开启'),
            action: SnackBarAction(
              label: '去设置',
              onPressed: () => service.openSystemSettings(),
            ),
          ),
        );
    }
    return false;
  }

  final store = ref.read(settings.notifier);
  await store.put('pushEnabled', true);
  final opts = ref.read(settings);
  final leads = pushLeadMinutesOf(opts);
  final count = await service.sync(
    enabled: true,
    applications: ref.read(board),
    customList: ref.read(countdowns),
    leadMinutes: leads,
  );
  Haptics.success();
  if (context.mounted) {
    notice(
      context,
      count > 0
          ? '已开启本地推送，已安排 $count 条提醒'
          : '已开启本地推送，新增笔面试或倒计时将自动提醒',
    );
  }
  return true;
}

/// Bottom sheet for configuring local push notifications, reminder lead times,
/// and sending a test notification.
Future<void> showNotificationSettingsSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => const _NotificationSettingsSheet(),
    );

class _NotificationSettingsSheet extends ConsumerWidget {
  const _NotificationSettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = paletteOf(context);
    final opts = ref.watch(settings);
    final enabled = pushEnabledOf(opts);
    final leads = pushLeadMinutesOf(opts);
    final applications = ref.watch(board);
    final customList = ref.watch(countdowns);
    final service = ref.read(notificationServiceProvider);
    final plannedCount = enabled
        ? buildReminderPlan(
            applications: applications,
            customList: customList,
            leadMinutes: leads,
          ).length
        : 0;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '本地推送提醒',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '无需服务器，在预约的笔试、面试和倒计时开始前本地提醒',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Glass(
              SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                secondary: IconBadge(
                  enabled
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_off_outlined,
                  size: 36,
                  iconSize: 18,
                  radius: 11,
                  color: enabled ? p.accent : p.textSecondary,
                ),
                title: Text(
                  '开启本地推送',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: p.textPrimary,
                  ),
                ),
                subtitle: Text(
                  enabled
                      ? (plannedCount > 0
                            ? '当前已安排 $plannedCount 条待触发提醒'
                            : '已就绪，新增日程后自动排期')
                      : '关闭后不会发送任何本地提醒',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                value: enabled,
                onChanged: (v) async {
                  if (v) {
                    await enableLocalPush(context, ref);
                  } else {
                    Haptics.tap();
                    await ref.read(settings.notifier).put('pushEnabled', false);
                    await service.sync(
                      enabled: false,
                      applications: applications,
                      customList: customList,
                      leadMinutes: leads,
                    );
                    if (context.mounted) notice(context, '已关闭本地推送提醒');
                  }
                },
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                '提醒时机（可多选）',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final minutes in pushLeadMinuteOptions)
                  FilterChip(
                    label: Text(formatLeadMinutes(minutes)),
                    selected: leads.contains(minutes),
                    onSelected: (selected) async {
                      Haptics.tick();
                      final next = Set<int>.of(leads);
                      if (selected) {
                        next.add(minutes);
                      } else if (next.length > 1) {
                        next.remove(minutes);
                      } else {
                        notice(context, '至少保留一个提醒时机');
                        return;
                      }
                      final sorted = next.toList()
                        ..sort((a, b) => b.compareTo(a));
                      await ref
                          .read(settings.notifier)
                          .put('pushLeadMinutes', sorted);
                    },
                  ),
              ],
            ),
            if (!service.supportsScheduledNotifications) ...[
              const SizedBox(height: 12),
              Text(
                '当前平台暂不支持定时后台提醒，请在 Android / iOS / macOS 设备上使用完整提醒功能。',
                style: TextStyle(fontSize: 12, color: p.textTertiary),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: PressScale(
                    scale: 0.97,
                    haptic: true,
                    child: OutlinedButton.icon(
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        size: 18,
                      ),
                      label: const Text('发送测试提醒'),
                      onPressed: () async {
                        final granted = await service.requestPermission();
                        if (!granted) {
                          Haptics.error();
                          if (context.mounted) {
                            notice(context, '未获得通知权限，请在系统设置中允许通知');
                          }
                          return;
                        }
                        await service.sendTestNotification();
                        Haptics.success();
                        if (context.mounted) {
                          notice(context, '已发送一条测试提醒');
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.outlined(
                  tooltip: '系统通知设置',
                  onPressed: () {
                    Haptics.tick();
                    service.openSystemSettings();
                  },
                  icon: const Icon(Icons.settings_outlined, size: 20),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
