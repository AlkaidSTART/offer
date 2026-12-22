import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offer/details.dart';
import 'package:offer/discovery.dart';
import 'package:offer/main.dart';
import 'package:offer/model.dart';
import 'package:offer/settings.dart';
import 'package:offer/transfer.dart';
import 'package:offer/welcome.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('JSON 和 CSV 导入预览识别新增、重复和空公司名', () {
    final rows = samples();
    for (final json in [true, false]) {
      final text = encodeRecords(rows, json);
      final plan = ImportPlan(text, json, [rows[0]]);
      expect(plan.added.length, 4);
      expect(plan.conflicts.length, 1);
    }
    final bad = ImportPlan('公司名称,岗位名称\n,前端\n测试,客户端', false, []);
    expect(bad.errors, hasLength(1));
    expect(bad.added.single.company, '测试');
  });
  testWidgets('小屏二级页面渲染与状态编辑', (t) async {
    t.view.physicalSize = const Size(320, 680);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [storage.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    final rows = samples();
    await container.read(board.notifier).replace([
      rows[0].toggleArchive(),
      rows[1].recycle(),
      ...rows.skip(2),
    ]);
    final plan = ImportPlan('公司名称,岗位名称\n,前端\n测试,客户端', false, []);
    plan.conflicts.add(rows.first);
    Future<void> render(Widget child) async {
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            key: ValueKey(child),
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('zh', 'CN')],
            home: child,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: child.runtimeType.toString());
    }

    for (final page in <Widget>[
      EditPage(batch: batches.first),
      Timeline(rows.first),
      EditPage(batch: batches.first, old: rows.first),
      JobPage(jobs.first),
      const PreferencesPage(),
      const BoardSettings(),
      BatchesPage(batches.first),
      const TransferPage(),
      Stats(batches.first),
      Welcome(() {}),
      Favorites(jobs.toSet(), (_) {}),
      const ArchivePage(),
      const ArchivePage(key: ValueKey('trash'), trash: true),
      SnapshotPage(rows.first),
      const NewsPage(),
      ImportPage('投递记录.csv', plan),
      const StatusEditor('面试中', index: 1),
    ]) {
      await render(page);
    }
    await t.tap(find.text('状态名称'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '主管面');
    await t.tap(find.text('保存'));
    await t.pumpAndSettle();
    expect(find.text('主管面'), findsWidgets);
    await t.ensureVisible(find.text('保存修改'));
    await t.tap(find.text('保存修改'));
    await t.pumpAndSettle();
    expect(statuses(container.read(settings))[1]['name'], '主管面');
    await container.read(board.notifier).replace([]);
    await container.read(settings.notifier).put('started', true);
    await render(const Home());
    expect(find.text('还没有投递记录'), findsOneWidget);
  });
}
