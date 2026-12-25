import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/main.dart';
import 'package:offerbird/model.dart';
import 'package:offerbird/motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _openApplicationsTab(WidgetTester t) async {
  await t.tap(find.text('申请').last);
  await t.pumpAndSettle();
  expect(find.text('我的投递'), findsOneWidget);
}

void main() {
  testWidgets('申请路由短分组按状态折叠，带 iOS 弹簧动效且可打断、可持久化', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final seeded = [
      Application('字节跳动', '前端开发', '北京', batches.first, [
        event('面试中', '二面', '明天 14:00'),
      ]),
      Application('腾讯', '客户端开发', '深圳', batches.first, [
        event('已投递', '网申已提交', '昨天'),
      ]),
      Application('美团', '后端开发', '北京', batches.first, [
        event('已结束', '流程结束', '3 天前'),
      ]),
    ];

    SharedPreferences.setMockInitialValues({
      'ui.preview.v1': jsonEncode(seeded),
    });
    final prefs = await SharedPreferences.getInstance();

    await t.pumpWidget(
      ProviderScope(
        overrides: [storage.overrideWithValue(prefs)],
        child: const MyApp(),
      ),
    );
    await t.pumpAndSettle();
    await _openApplicationsTab(t);

    expect(find.byType(IosCollapsible), findsNWidgets(3));
    expect(find.byType(IosDisclosureChevron), findsNWidgets(3));
    expect(find.text('字节跳动'), findsOneWidget);
    expect(find.text('腾讯'), findsOneWidget);
    expect(find.text('美团'), findsOneWidget);

    // Tap "面试中 1" to collapse only that stage.
    final interviewHeader = find.text('面试中 1').last;
    await t.tap(interviewHeader);
    await t.pump();
    // Mid-spring frame: card is still visible while folding (not vanished on frame 0).
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('字节跳动'), findsOneWidget);

    await t.pumpAndSettle();
    expect(find.text('字节跳动'), findsNothing);
    // Other stages remain expanded.
    expect(find.text('腾讯'), findsOneWidget);
    expect(find.text('美团'), findsOneWidget);
    expect(prefs.getStringList('ui.applications.closed'), contains('面试中'));

    // Interruptible re-expand -> tap mid-expand -> settle cleanly.
    await t.tap(interviewHeader);
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    expect(find.text('字节跳动'), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.text('字节跳动'), findsOneWidget);
    expect(prefs.getStringList('ui.applications.closed'), isEmpty);

    // Collapse "已结束 1" and verify persistence after remounting the app.
    await t.tap(find.text('已结束 1').last);
    await t.pumpAndSettle();
    expect(find.text('美团'), findsNothing);
    expect(prefs.getStringList('ui.applications.closed'), contains('已结束'));

    await t.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [storage.overrideWithValue(prefs)],
        child: const MyApp(),
      ),
    );
    await t.pumpAndSettle();
    await _openApplicationsTab(t);
    expect(find.text('美团'), findsNothing);
    expect(find.text('字节跳动'), findsOneWidget);
  });

  testWidgets('申请路由长分组（300条）使用 SliverIosCollapsible 懒加载并平滑折叠展开', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    const n = 300;
    SharedPreferences.setMockInitialValues({
      'ui.preview.v1': jsonEncode([
        for (int i = 0; i < n; i++)
          Application('历史公司$i', '研发工程师', '上海', batches.first, [
            event('已投递', '已投递', '3 天前'),
          ]),
      ]),
    });
    final prefs = await SharedPreferences.getInstance();

    await t.pumpWidget(
      ProviderScope(
        overrides: [storage.overrideWithValue(prefs)],
        child: const MyApp(),
      ),
    );
    await t.pumpAndSettle();
    await _openApplicationsTab(t);

    expect(find.byType(SliverIosCollapsible), findsOneWidget);
    final rows = find.byWidgetPredicate(
      (w) => w is Text && (w.data?.startsWith('历史公司') ?? false),
    );
    expect(find.text('历史公司0'), findsOneWidget);
    // Lazy sliver: only viewport + cache items are built.
    expect(rows.evaluate().length, lessThan(25));

    final sectionHeader = find.text('已投递 $n').last;
    await t.tap(sectionHeader);
    await t.pump();
    // Mid-spring collapse: still visible while folding smoothly.
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('历史公司0'), findsOneWidget);

    await t.pumpAndSettle();
    expect(rows, findsNothing);

    // Re-expand smoothly and remain lazy.
    await t.tap(sectionHeader);
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('历史公司0'), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.text('历史公司0'), findsOneWidget);
    expect(rows.evaluate().length, lessThan(25));
  });
}
