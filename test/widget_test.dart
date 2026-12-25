import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/main.dart';
import 'package:offerbird/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('搜索、浏览、取消、保存和本地恢复', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await t.pumpWidget(
      ProviderScope(
        overrides: [storage.overrideWithValue(prefs)],
        child: const MyApp(),
      ),
    );
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f.first);
      await t.tap(f.first);
      await t.pumpAndSettle();
    }

    await tap(find.text('开始使用'));
    expect(find.text('我的投递'), findsOneWidget);
    expect(find.text('还没有投递记录'), findsOneWidget);
    await tap(find.text('发现'));
    expect(find.text('暂无岗位'), findsWidgets);
    await tap(find.text('管理'));
    await tap(find.text('新增投递'));
    await tap(find.text('保存'));
    expect(find.text('请输入公司名称'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '测试公司');
    await tap(find.text('保存'));
    expect(find.text('测试公司'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '不存在的公司');
    await t.pumpAndSettle();
    expect(find.text('测试公司'), findsNothing);
    await tap(find.byIcon(Icons.clear));
    await tap(find.text('测试公司'));
    await tap(find.text('更新进度'));
    await tap(find.text('看板分组'));
    await tap(find.text('Offer'));
    await tap(find.text('保存进展'));
    final container = ProviderContainer(
      overrides: [storage.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    final record = container.read(board).first;
    expect(record.company, '测试公司');
    expect(record.events.length, 2);
    expect(record.stage, 'Offer');
    await tap(find.text('测试公司'));
    await tap(find.text('归档投递'));
    expect(find.text('测试公司'), findsNothing);
    await tap(find.text('管理'));
    await tap(find.text('已归档投递'));
    await tap(find.text('取消归档'));
    expect(find.text('暂无归档记录'), findsOneWidget);
    await tap(find.byType(BackButton));
    await tap(find.text('进度'));
    await tap(find.text('测试公司'));
    await tap(find.text('更新进度'));
    await tap(find.text('看板分组'));
    await tap(find.text('面试中'));
    await tap(find.text('结果'));
    await tap(find.text('未通过'));
    await tap(find.text('保存进展'));
    expect(find.text('一面未通过'), findsOneWidget);
  });
}
