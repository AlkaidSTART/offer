import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'model.dart';

/// Supported lead-time choices (in minutes) before a scheduled event.
const pushLeadMinuteOptions = [1440, 120, 60, 30, 15, 0];

/// Default lead times when the user enables local push reminders.
const defaultPushLeadMinutes = [60, 15];

/// Maximum number of scheduled reminders kept pending at once.
/// iOS enforces a hard cap of 64 pending local notifications per app.
const maxScheduledReminders = 60;

/// Notification channel metadata for Android 8.0+.
const reminderChannelId = 'offerbird_reminders';
const reminderChannelName = '笔面试与日程提醒';
const reminderChannelDescription = '在预约的笔试、面试和自定义倒计时开始前发送本地提醒';

/// Whether local push reminders are enabled in user settings.
bool pushEnabledOf(Map<String, dynamic> opts) => opts['pushEnabled'] == true;

/// Configured reminder lead times (in minutes), sorted descending.
List<int> pushLeadMinutesOf(Map<String, dynamic> opts) {
  final raw = opts['pushLeadMinutes'];
  if (raw is! List) return List<int>.of(defaultPushLeadMinutes);
  final parsed = <int>{
    for (final item in raw)
      if (item is num && pushLeadMinuteOptions.contains(item.toInt()))
        item.toInt(),
  }.toList()
    ..sort((a, b) => b.compareTo(a));
  return parsed.isEmpty ? List<int>.of(defaultPushLeadMinutes) : parsed;
}

/// Human-readable label for a reminder lead time in minutes.
String formatLeadMinutes(int minutes) {
  if (minutes <= 0) return '开始时';
  if (minutes >= 1440 && minutes % 1440 == 0) {
    return '提前 ${minutes ~/ 1440} 天';
  }
  if (minutes >= 60 && minutes % 60 == 0) {
    return '提前 ${minutes ~/ 60} 小时';
  }
  return '提前 $minutes 分钟';
}

/// Concise summary of active lead times for settings rows.
String formatLeadMinutesSummary(List<int> minutes) {
  if (minutes.isEmpty) return '未设置';
  final sorted = [...minutes]..sort((a, b) => b.compareTo(a));
  return sorted.map(formatLeadMinutes).join('、');
}

/// A single local notification scheduled to fire at [scheduledAt].
class ScheduledReminder {
  final int id;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final String payload;

  const ScheduledReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.payload,
  });
}

/// Parsed payload carried by a tapped reminder notification.
sealed class NotificationTapTarget {
  const NotificationTapTarget();
}

final class ApplicationTapTarget extends NotificationTapTarget {
  final String company;
  final String role;
  final String batch;

  const ApplicationTapTarget({
    required this.company,
    required this.role,
    required this.batch,
  });
}

final class CustomCountdownTapTarget extends NotificationTapTarget {
  final String id;

  const CustomCountdownTapTarget({required this.id});
}

/// Parses a JSON notification payload into a strongly typed navigation target.
NotificationTapTarget? parseNotificationPayload(String? payload) {
  if (payload == null || payload.isEmpty) return null;
  try {
    final decoded = jsonDecode(payload);
    if (decoded is! Map) return null;
    final type = decoded['type'];
    if (type == 'application') {
      return ApplicationTapTarget(
        company: (decoded['company'] ?? '').toString(),
        role: (decoded['role'] ?? '').toString(),
        batch: (decoded['batch'] ?? '').toString(),
      );
    }
    if (type == 'custom') {
      return CustomCountdownTapTarget(
        id: (decoded['id'] ?? '').toString(),
      );
    }
  } catch (_) {
    return null;
  }
  return null;
}

/// Deterministic positive 31-bit notification ID using FNV-1a.
int stableNotificationId(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash == 0 ? 1 : hash;
}

String _leadSuffix(int minutes) {
  if (minutes <= 0) return '即将开始';
  if (minutes >= 1440 && minutes % 1440 == 0) {
    return '${minutes ~/ 1440} 天后';
  }
  if (minutes >= 60 && minutes % 60 == 0) {
    return '${minutes ~/ 60} 小时后';
  }
  return '$minutes 分钟后';
}

/// Builds the sorted, capped list of future local notifications for all
/// upcoming application interviews/tests and active custom countdowns.
List<ScheduledReminder> buildReminderPlan({
  required List<Application> applications,
  required List<CustomCountdown> customList,
  required List<int> leadMinutes,
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final uniqueLeads = <int>{...leadMinutes}.toList()
    ..sort((a, b) => b.compareTo(a));
  if (uniqueLeads.isEmpty) return const [];

  final reminders = <ScheduledReminder>[];

  for (final app in applications) {
    if (!app.visible || app.archived || !app.isUpcomingInterview) continue;
    final targetAt = app.scheduledAt;
    if (targetAt == null) continue;

    final kindLabel = app.stage == '笔试' ? '笔试提醒' : '面试提醒';
    final detail = [
      app.company,
      app.role,
      app.status,
    ].where((s) => s.isNotEmpty).join(' · ');
    final timeLabel = formatRelativeTime(targetAt);
    final payload = jsonEncode({
      'type': 'application',
      'company': app.company,
      'role': app.role,
      'batch': app.batch,
    });

    for (final lead in uniqueLeads) {
      final fireAt = targetAt.subtract(Duration(minutes: lead));
      if (!fireAt.isAfter(current)) continue;
      final key =
          'app|${app.company}|${app.role}|${app.batch}|${targetAt.millisecondsSinceEpoch}|$lead';
      reminders.add(
        ScheduledReminder(
          id: stableNotificationId(key),
          title: '$kindLabel · ${_leadSuffix(lead)}',
          body: '$detail（$timeLabel）',
          scheduledAt: fireAt,
          payload: payload,
        ),
      );
    }
  }

  for (final item in customList) {
    if (!item.isActive) continue;
    final targetAt = item.targetAt;
    final detail = [
      item.title,
      item.subtitle,
    ].where((s) => s.isNotEmpty).join(' · ');
    final timeLabel = formatRelativeTime(targetAt);
    final payload = jsonEncode({
      'type': 'custom',
      'id': item.id,
    });

    for (final lead in uniqueLeads) {
      final fireAt = targetAt.subtract(Duration(minutes: lead));
      if (!fireAt.isAfter(current)) continue;
      final key =
          'custom|${item.id}|${targetAt.millisecondsSinceEpoch}|$lead';
      reminders.add(
        ScheduledReminder(
          id: stableNotificationId(key),
          title: '日程提醒 · ${_leadSuffix(lead)}',
          body: '$detail（$timeLabel）',
          scheduledAt: fireAt,
          payload: payload,
        ),
      );
    }
  }

  reminders.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  if (reminders.length > maxScheduledReminders) {
    return reminders.sublist(0, maxScheduledReminders);
  }
  return reminders;
}

/// Low-level notification backend abstraction for testability.
abstract class NotificationBackend {
  bool get supportsScheduledNotifications;

  Future<String?> initialize({
    required void Function(String? payload) onNotificationTap,
  });

  Future<bool> requestPermission();

  Future<bool?> openSystemSettings();

  Future<void> syncScheduled(List<ScheduledReminder> reminders);

  Future<void> cancelAllScheduled();

  Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
    String? payload,
  });
}

/// Production backend powered by `flutter_local_notifications` + `timezone`.
class FlutterLocalNotificationBackend implements NotificationBackend {
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  bool _tzInitialized = false;

  FlutterLocalNotificationBackend([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  @override
  bool get supportsScheduledNotifications {
    if (kIsWeb) return false;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS ||
      TargetPlatform.windows => true,
      TargetPlatform.linux || TargetPlatform.fuchsia => false,
    };
  }

  Future<void> _ensureTimeZone() async {
    if (_tzInitialized) return;
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fallback to Asia/Shanghai when offset is +8, otherwise UTC.
      final offsetHours = DateTime.now().timeZoneOffset.inHours;
      if (offsetHours == 8) {
        try {
          tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
        } catch (_) {
          tz.setLocalLocation(tz.UTC);
        }
      } else {
        tz.setLocalLocation(tz.UTC);
      }
    }
    _tzInitialized = true;
  }

  NotificationDetails _details() => const NotificationDetails(
    android: AndroidNotificationDetails(
      reminderChannelId,
      reminderChannelName,
      channelDescription: reminderChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      presentBanner: true,
      presentList: true,
    ),
    macOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      presentBanner: true,
      presentList: true,
    ),
    linux: LinuxNotificationDetails(
      urgency: LinuxNotificationUrgency.normal,
    ),
  );

  @override
  Future<String?> initialize({
    required void Function(String? payload) onNotificationTap,
  }) async {
    if (_initialized) return null;
    try {
      await _ensureTimeZone();
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        linux: LinuxInitializationSettings(defaultActionName: '打开 OfferBird'),
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          onNotificationTap(response.payload);
        },
      );
      _initialized = true;
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        return launchDetails?.notificationResponse?.payload;
      }
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } catch (_) {
      return null;
    }
    return null;
  }

  @override
  Future<bool> requestPermission() async {
    try {
      if (kIsWeb) {
        final web = _plugin
            .resolvePlatformSpecificImplementation<
              WebFlutterLocalNotificationsPlugin
            >();
        return await web?.requestNotificationsPermission() ?? false;
      }
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final android = _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
          final granted =
              await android?.requestNotificationsPermission() ?? true;
          return granted;
        case TargetPlatform.iOS:
          final ios = _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >();
          return await ios?.requestPermissions(
                alert: true,
                badge: true,
                sound: true,
              ) ??
              false;
        case TargetPlatform.macOS:
          final macos = _plugin
              .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin
              >();
          return await macos?.requestPermissions(
                alert: true,
                badge: true,
                sound: true,
              ) ??
              false;
        case TargetPlatform.linux:
        case TargetPlatform.windows:
        case TargetPlatform.fuchsia:
          return true;
      }
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool?> openSystemSettings() async {
    try {
      return await _plugin.openAppNotificationSettings();
    } catch (_) {
      return false;
    }
  }

  Future<AndroidScheduleMode> _resolveAndroidScheduleMode() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final canExact = await android?.canScheduleExactNotifications() ?? false;
      return canExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (_) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  @override
  Future<void> syncScheduled(List<ScheduledReminder> reminders) async {
    if (!supportsScheduledNotifications) return;
    try {
      await _ensureTimeZone();
      await _plugin.cancelAllPendingNotifications();
      if (reminders.isEmpty) return;

      final details = _details();
      final scheduleMode = await _resolveAndroidScheduleMode();
      for (final item in reminders) {
        final tzDate = tz.TZDateTime.from(item.scheduledAt, tz.local);
        await _plugin.zonedSchedule(
          id: item.id,
          title: item.title,
          body: item.body,
          scheduledDate: tzDate,
          notificationDetails: details,
          androidScheduleMode: scheduleMode,
          payload: item.payload,
        );
      }
    } on MissingPluginException {
      // Ignored in test environments without platform channels.
    } on PlatformException {
      // Ignored when OS notification permissions are revoked or unavailable.
    } catch (_) {
      // Never crash app state updates due to notification scheduling failures.
    }
  }

  @override
  Future<void> cancelAllScheduled() async {
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {
      // Ignore platform errors.
    }
  }

  @override
  Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details(),
        payload: payload,
      );
    } on MissingPluginException {
      // Ignored in tests.
    } on PlatformException {
      // Ignored if permission was denied.
    }
  }
}

/// High-level local push coordinator used across the app.
class LocalNotificationService {
  final NotificationBackend _backend;
  final _tapController = StreamController<NotificationTapTarget>.broadcast();
  bool _initialized = false;
  NotificationTapTarget? _pendingLaunchTarget;

  LocalNotificationService({NotificationBackend? backend})
    : _backend = backend ?? FlutterLocalNotificationBackend();

  /// Stream of notification tap targets when the user taps a notification.
  Stream<NotificationTapTarget> get taps => _tapController.stream;

  /// Whether the current platform supports future scheduled reminders.
  bool get supportsScheduledNotifications =>
      _backend.supportsScheduledNotifications;

  /// Consumes any notification target that launched the app from cold start.
  NotificationTapTarget? takePendingLaunchTarget() {
    final target = _pendingLaunchTarget;
    _pendingLaunchTarget = null;
    return target;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    final launchPayload = await _backend.initialize(
      onNotificationTap: (payload) {
        final target = parseNotificationPayload(payload);
        if (target != null && !_tapController.isClosed) {
          _tapController.add(target);
        }
      },
    );
    _pendingLaunchTarget = parseNotificationPayload(launchPayload);
  }

  Future<bool> requestPermission() async {
    await initialize();
    return _backend.requestPermission();
  }

  Future<bool?> openSystemSettings() => _backend.openSystemSettings();

  /// Synchronizes all pending local reminders with current app data.
  /// Returns the number of reminders scheduled.
  Future<int> sync({
    required bool enabled,
    required List<Application> applications,
    required List<CustomCountdown> customList,
    required List<int> leadMinutes,
    DateTime? now,
  }) async {
    await initialize();
    if (!enabled) {
      await _backend.cancelAllScheduled();
      return 0;
    }
    final plan = buildReminderPlan(
      applications: applications,
      customList: customList,
      leadMinutes: leadMinutes,
      now: now,
    );
    await _backend.syncScheduled(plan);
    return plan.length;
  }

  Future<void> sendTestNotification() async {
    await initialize();
    await _backend.showImmediate(
      id: 999999,
      title: 'OfferBird 本地提醒已就绪',
      body: '笔试、面试和自定义倒计时将在预约时间前自动提醒你。',
    );
  }

  void dispose() {
    _tapController.close();
  }
}

/// Riverpod provider for the app-wide [LocalNotificationService].
final notificationServiceProvider = Provider<LocalNotificationService>((ref) {
  final service = LocalNotificationService();
  ref.onDispose(service.dispose);
  return service;
});
