import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offerbird/main.dart';
import 'package:offerbird/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const n = 300;
  testWidgets('同一阶段 $n 条投递按需加载', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final a = Application(
      '微信',
      'iOS 开发',
      '广州',
      batches.first,
      [event('面试中', '二面', '明天 14:00')],
    );
    SharedPreferences.setMockInitialValues({
      'ui.preview.v1': jsonEncode([
        for (int i = 0; i < n; i++)
          Application('测试$i', a.role, a.city, a.batch, a.events),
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
    final rows = find.byWidgetPredicate(
      (w) => w is Text && (w.data?.startsWith('测试') ?? false),
    );
    expect(find.text('测试0'), findsOneWidget);
    expect(rows.evaluate().length, lessThan(25));
    final section = find.text('面试中 $n').last;
    await t.tap(section);
    await t.pumpAndSettle();
    expect(rows, findsNothing);
    await t.tap(section);
    await t.pumpAndSettle();
    await t.enterText(find.byType(EditableText).first, '测试299');
    await t.pumpAndSettle();
    expect(rows, findsOneWidget);
    await t.enterText(find.byType(EditableText).first, '');
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('测试299'),
      550,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 70,
    );
    await t.pumpAndSettle();
    expect(find.text('测试299'), findsOneWidget);
  });
}
