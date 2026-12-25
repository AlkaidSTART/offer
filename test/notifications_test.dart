import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/glass.dart' show AppPalette, AppThemeMode;
import 'package:offerbird/model.dart';
import 'package:offerbird/notification_sheet.dart';
import 'package:offerbird/notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeNotificationBackend implements NotificationBackend {
  bool permissionGranted;
  String? launchPayload;
  void Function(String? payload)? _onTap;

  int initializeCalls = 0;
  int requestPermissionCalls = 0;
  int cancelAllCalls = 0;
  int openSettingsCalls = 0;
  List<ScheduledReminder> scheduled = const [];
  final List<(int, String, String)> shown = [];

  FakeNotificationBackend({
    this.permissionGranted = true,
    this.launchPayload,
  });

  @override
  bool get supportsScheduledNotifications => true;

  @override
  Future<String?> initialize({
    required void Function(String? payload) onNotificationTap,
  }) async {
    initializeCalls++;
    _onTap = onNotificationTap;
    return launchPayload;
  }

  void simulateTap(String? payload) => _onTap?.call(payload);

  @override
  Future<bool> requestPermission() async {
    requestPermissionCalls++;
    return permissionGranted;
  }

  @override
  Future<bool?> openSystemSettings() async {
    openSettingsCalls++;
    return true;
  }

  @override
  Future<void> syncScheduled(List<ScheduledReminder> reminders) async {
    scheduled = List<ScheduledReminder>.of(reminders);
  }

  @override
  Future<void> cancelAllScheduled() async {
    cancelAllCalls++;
    scheduled = const [];
  }

  @override
  Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    shown.add((id, title, body));
  }
}

Application _scheduledApp({
  required String company,
  required String role,
  required DateTime scheduledAt,
  String stage = '面试中',
  String status = '一面',
  String batch = '2027 春招',
  bool archived = false,
  DateTime? deleted,
}) => Application(
  company,
  role,
  '北京',
  batch,
  [
    {
      'stage': stage,
      'status': status,
      'time': '今天',
      'note': '',
      'scheduled': scheduledAt.toIso8601String(),
    },
  ],
  archived: archived,
  deleted: deleted,
);

void main() {
  group('buildReminderPlan', () {
    test('plans sorted future reminders for interviews, tests and countdowns', () {
      final now = DateTime(2026, 12, 25, 10, 0);
      final apps = [
        _scheduledApp(
          company: '字节跳动',
          role: '客户端开发',
          scheduledAt: now.add(const Duration(hours: 3)),
          stage: '面试中',
          status: '一面',
        ),
        _scheduledApp(
          company: '腾讯',
          role: '后端开发',
          scheduledAt: now.add(const Duration(minutes: 40)),
          stage: '笔试',
          status: '笔试已安排',
        ),
        // Archived / deleted / Offer should be skipped.
        _scheduledApp(
          company: '归档公司',
          role: '研发',
          scheduledAt: now.add(const Duration(hours: 5)),
          archived: true,
        ),
        _scheduledApp(
          company: '回收站公司',
          role: '研发',
          scheduledAt: now.add(const Duration(hours: 5)),
          deleted: now,
        ),
        _scheduledApp(
          company: '已拿Offer公司',
          role: '研发',
          scheduledAt: now.add(const Duration(hours: 5)),
          stage: 'Offer',
          status: 'Offer',
        ),
      ];
      final custom = [
        CustomCountdown(
          id: 'c1',
          title: '简历投递截止',
          subtitle: '美团春招',
          targetAt: now.add(const Duration(hours: 2)),
        ),
        CustomCountdown(
          id: 'c_old',
          title: '已过期日程',
          targetAt: now.subtract(const Duration(hours: 5)),
        ),
      ];

      final plan = buildReminderPlan(
        applications: apps,
        customList: custom,
        leadMinutes: const [60, 15],
        now: now,
      );

      // 腾讯 (40m away): 60m lead is in past -> skipped; 15m lead (+25m) kept.
      // 美团 custom (2h away): +60m and +105m kept.
      // 字节 (3h away): +120m and +165m kept.
      expect(plan.length, 5);
      expect(plan[0].title, '笔试提醒 · 15 分钟后');
      expect(plan[0].body, contains('腾讯'));
      expect(plan[1].title, '日程提醒 · 1 小时后');
      expect(plan[1].body, contains('简历投递截止'));
      expect(plan[2].title, '日程提醒 · 15 分钟后');
      expect(plan[3].title, '面试提醒 · 1 小时后');
      expect(plan[3].body, contains('字节跳动'));
      expect(plan[4].title, '面试提醒 · 15 分钟后');

      for (var i = 1; i < plan.length; i++) {
        expect(
          plan[i].scheduledAt.isAfter(plan[i - 1].scheduledAt) ||
              plan[i].scheduledAt.isAtSameMomentAs(plan[i - 1].scheduledAt),
          isTrue,
        );
      }

      final parsedApp = parseNotificationPayload(plan[3].payload);
      expect(parsedApp, isA<ApplicationTapTarget>());
      final appTarget = parsedApp! as ApplicationTapTarget;
      expect(appTarget.company, '字节跳动');
      expect(appTarget.role, '客户端开发');

      final parsedCustom = parseNotificationPayload(plan[1].payload);
      expect(parsedCustom, isA<CustomCountdownTapTarget>());
      expect((parsedCustom! as CustomCountdownTapTarget).id, 'c1');
    });

    test('caps scheduled reminders at maxScheduledReminders', () {
      final now = DateTime(2026, 12, 25, 10, 0);
      final custom = [
        for (var i = 1; i <= 40; i++)
          CustomCountdown(
            id: 'c$i',
            title: '日程 $i',
            targetAt: now.add(Duration(days: i)),
          ),
      ];
      final plan = buildReminderPlan(
        applications: const [],
        customList: custom,
        leadMinutes: const [60, 15],
        now: now,
      );
      expect(plan.length, maxScheduledReminders);
      expect(plan.first.body, contains('日程 1'));
    });
  });

  group('LocalNotificationService', () {
    test('syncs and cancels reminders and forwards tap payloads', () async {
      final backend = FakeNotificationBackend(
        launchPayload: '{"type":"custom","id":"boot1"}',
      );
      final service = LocalNotificationService(backend: backend);
      addTearDown(service.dispose);

      await service.initialize();
      final launch = service.takePendingLaunchTarget();
      expect(launch, isA<CustomCountdownTapTarget>());
      expect((launch! as CustomCountdownTapTarget).id, 'boot1');
      expect(service.takePendingLaunchTarget(), isNull);

      final taps = <NotificationTapTarget>[];
      final sub = service.taps.listen(taps.add);
      addTearDown(sub.cancel);
      backend.simulateTap(
        '{"type":"application","company":"百度","role":"算法","batch":"2027 春招"}',
      );
      await Future<void>.delayed(Duration.zero);
      expect(taps.single, isA<ApplicationTapTarget>());

      final now = DateTime(2026, 12, 25, 10, 0);
      final count = await service.sync(
        enabled: true,
        applications: [
          _scheduledApp(
            company: '字节跳动',
            role: '前端',
            scheduledAt: now.add(const Duration(hours: 3)),
          ),
        ],
        customList: const [],
        leadMinutes: const [60, 15],
        now: now,
      );
      expect(count, 2);
      expect(backend.scheduled.length, 2);

      final afterDisable = await service.sync(
        enabled: false,
        applications: const [],
        customList: const [],
        leadMinutes: const [60, 15],
        now: now,
      );
      expect(afterDisable, 0);
      expect(backend.cancelAllCalls, 1);
      expect(backend.scheduled, isEmpty);
    });
  });

  group('Notification settings sheet UI', () {
    testWidgets('enables push, updates lead times, and sends test notification', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final backend = FakeNotificationBackend(permissionGranted: true);
      final service = LocalNotificationService(backend: backend);
      addTearDown(service.dispose);

      final palette = AppPalette.resolve(AppThemeMode.fromKey(null));
      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storage.overrideWithValue(prefs),
            notificationServiceProvider.overrideWithValue(service),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                theme: ThemeData(extensions: [palette]),
                home: Scaffold(
                  body: Builder(
                    builder: (ctx) => Center(
                      child: FilledButton(
                        onPressed: () => showNotificationSettingsSheet(ctx),
                        child: const Text('打开推送设置'),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('打开推送设置'));
      await tester.pumpAndSettle();

      expect(find.text('本地推送提醒'), findsOneWidget);
      expect(find.text('开启本地推送'), findsOneWidget);

      // Toggle ON
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(backend.requestPermissionCalls, 1);
      expect(pushEnabledOf(container.read(settings)), isTrue);

      // Add "提前 1 天"
      await tester.tap(find.text('提前 1 天'));
      await tester.pumpAndSettle();
      expect(pushLeadMinutesOf(container.read(settings)), [1440, 60, 15]);

      // Send test notification
      await tester.tap(find.text('发送测试提醒'));
      await tester.pumpAndSettle();
      expect(backend.shown.length, 1);
      expect(backend.shown.first.$2, contains('OfferBird'));
    });
  });
}
