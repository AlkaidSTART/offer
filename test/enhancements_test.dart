import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/glass.dart';
import 'package:offerbird/main.dart';
import 'package:offerbird/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('简约统一背景与低饱和语义配色校验', () {
    for (final mode in AppThemeMode.values) {
      final p = AppPalette.resolve(mode);
      // Unified flat page background without colored ambient gradients.
      expect(p.ambientTop.a, 0);
      expect(p.ambientBottom.a, 0);
      expect(p.cardTop, p.cardBottom);
      // Distinct, calm semantic stage colors across both light and cream modes.
      expect(p.stageInterview, const Color(0xff7f6fa6));
      expect(p.stageOffer, const Color(0xff548c6b));
      expect(p.stageApplied, const Color(0xff5f81b3));
    }

    // Company palette has diverse hues across the color wheel.
    expect(companyPalette.length, greaterThanOrEqualTo(12));
    final hueBuckets = companyPalette
        .map((c) => (HSLColor.fromColor(Color(c)).hue ~/ 40))
        .toSet();
    expect(hueBuckets.length, greaterThanOrEqualTo(6));
  });

  test('自定义倒计时 API 增删改与持久化正常', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [storage.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    final target = DateTime.now().add(const Duration(hours: 6));
    final cd = CustomCountdown(
      id: 'cd_1',
      title: '字节二面',
      subtitle: '客户端开发',
      targetAt: target,
      colorValue: dopamineColors[4],
    );

    await container.read(countdowns.notifier).add(cd);
    expect(container.read(countdowns), hasLength(1));
    expect(container.read(countdowns).first.title, '字节二面');

    await container
        .read(countdowns.notifier)
        .update(cd.copyWith(title: '字节终面'));
    expect(container.read(countdowns).first.title, '字节终面');

    // Re-read from fresh ProviderContainer to confirm persistence.
    final container2 = ProviderContainer(
      overrides: [storage.overrideWithValue(prefs)],
    );
    addTearDown(container2.dispose);
    expect(container2.read(countdowns).single.title, '字节终面');

    await container2.read(countdowns.notifier).remove('cd_1');
    expect(container2.read(countdowns), isEmpty);
  });

  testWidgets('申请路由新建 Speed-Dial（新增投递/新增面试/自定义倒计时）与批次内联新增修改正常', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [storage.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    await container.read(settings.notifier).put('started', true);

    await t.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await t.pumpAndSettle();

    // 1. Overview tab renders countdown section & inline batch picker
    expect(find.text('概览'), findsWidgets);
    expect(find.text('面试倒计时'), findsOneWidget);

    // Open batch picker from top pill and add a new batch inline
    await t.tap(find.text(batches.first));
    await t.pumpAndSettle();
    expect(find.text('新增批次'), findsOneWidget);
    await t.tap(find.text('新增批次'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '2027 暑期实习');
    await t.tap(find.text('保存'));
    await t.pumpAndSettle();
    expect(find.text('2027 暑期实习'), findsOneWidget);

    // Re-open batch picker and rename the new batch inline
    await t.tap(find.text('2027 暑期实习'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('修改批次').first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '2027 暑期冲刺');
    await t.tap(find.text('保存'));
    await t.pumpAndSettle();
    expect(find.text('2027 暑期冲刺'), findsOneWidget);

    // 2. Switch to Applications tab ("申请") and expand Speed-Dial FAB
    await t.tap(find.text('申请'));
    await t.pumpAndSettle();
    expect(find.text('我的投递'), findsOneWidget);

    await t.tap(find.byTooltip('新建'));
    await t.pumpAndSettle();
    expect(find.text('新增投递'), findsWidgets);
    expect(find.text('新增面试'), findsOneWidget);
    expect(find.text('自定义倒计时'), findsOneWidget);

    // 3. Tap "自定义倒计时" and create a countdown
    await t.tap(find.text('自定义倒计时'));
    await t.pumpAndSettle();
    await t.enterText(find.widgetWithText(TextField, '提醒标题 *'), '腾讯一面');
    await t.ensureVisible(find.text('创建倒计时'));
    await t.tap(find.text('创建倒计时'));
    await t.pumpAndSettle();

    expect(container.read(countdowns), hasLength(1));
    expect(container.read(countdowns).first.title, '腾讯一面');

    // Focus banner on Applications tab shows the custom countdown
    expect(find.textContaining('腾讯一面'), findsOneWidget);

    // Overview tab shows live countdown card with segmented units
    await t.tap(find.text('概览'));
    await t.pumpAndSettle();
    expect(find.text('腾讯一面'), findsOneWidget);
  });
}
