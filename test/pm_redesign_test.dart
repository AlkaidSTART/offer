import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/details.dart';
import 'package:offerbird/glass.dart';
import 'package:offerbird/main.dart';
import 'package:offerbird/model.dart';
import 'package:offerbird/transfer.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('JSON 完整备份包含配置与收藏并向后兼容', () {
    final row = Application('美团', '产品经理', '北京', batches.first, [
      event('面试中', '一面', '明天 14:00', '准备业务题'),
    ]);
    final encoded = encodeRecords(
      [row],
      true,
      options: {'theme': 'cream', 'current': batches.first},
      saved: const ['美团|产品经理|北京|校招'],
    );
    final plan = ImportPlan(encoded, true, const []);
    expect(plan.added, hasLength(1));
    expect(plan.options?['theme'], 'cream');
    expect(plan.saved, contains('美团|产品经理|北京|校招'));
  });

  testWidgets('浅色主题色板解析与首屏焦点卡、重复提示、撤销归档、编辑信息正常', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    expect(AppThemeMode.fromKey('dark'), AppThemeMode.light);
    expect(AppThemeMode.fromKey('system'), AppThemeMode.light);
    expect(AppPalette.resolve(AppThemeMode.light).mode, AppThemeMode.light);
    expect(AppPalette.resolve(AppThemeMode.cream).mode, AppThemeMode.cream);

    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final scheduled = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 14, 0);
    final app = Application(
      '美团',
      '产品经理',
      '北京',
      batches.first,
      [
        {
          ...event('面试中', '二面', '明天 14:00'),
          'scheduled': scheduled.toIso8601String(),
        },
      ],
      info: {'type': '校招', 'channel': '官网'},
    );

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [storage.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    await container.read(settings.notifier).put('started', true);
    await container.read(board.notifier).replace([app]);

    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MyApp(),
      ),
    );
    await t.pumpAndSettle();

    // 焦点卡显示即将到来的面试安排
    expect(find.textContaining('下一场安排'), findsOneWidget);
    // 默认公司图标渲染
    expect(find.byIcon(Icons.business_rounded), findsOneWidget);
    // 卡片右侧快捷编辑按钮存在，且可直接修改公司名/岗位而不产生虚假进展节点
    expect(find.byTooltip('编辑'), findsOneWidget);
    await t.tap(find.byTooltip('编辑'));
    await t.pumpAndSettle();
    expect(find.text('编辑投递'), findsOneWidget);
    expect(find.text('公司名称 *'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, '美团'), '美团优选');
    await t.ensureVisible(find.text('保存进展'));
    await t.tap(find.text('保存进展'));
    await t.pumpAndSettle();
    expect(container.read(board).first.company, '美团优选');
    expect(container.read(board).first.events, hasLength(1));

    // 恢复原名以便后续断言
    await container.read(board.notifier).save(app, container.read(board).first);
    await t.pumpAndSettle();

    // 归档后支持撤销，且 SnackBar 不遮挡底栏
    await t.tap(find.text('美团').first);
    await t.pumpAndSettle();
    await t.tap(find.text('编辑基本信息'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).at(1), '高级产品经理');
    await t.tap(find.text('保存修改'));
    await t.pumpAndSettle();
    expect(find.textContaining('高级产品经理'), findsOneWidget);

    await t.tap(find.text('归档投递'));
    await t.pumpAndSettle();
    expect(find.text('撤销'), findsOneWidget);
    await t.tap(find.text('撤销'));
    await t.pumpAndSettle();
    expect(container.read(board).first.archived, isFalse);

    // 新增重复公司时给出非阻断提示
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ThemeData(extensions: const [AppPalette.light]),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('zh', 'CN')],
          home: EditPage(batch: batches.first),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, '美团');
    await t.pumpAndSettle();
    expect(find.textContaining('已有 1 条「美团」的记录'), findsOneWidget);
  });
}
