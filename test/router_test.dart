import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/main.dart';
import 'package:offerbird/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('GoRouter 引导页分流、底部 Tab 路径同步与二级页面跳转', (t) async {
    t.view.physicalSize = const Size(520, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [storage.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    await t.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await t.pumpAndSettle();

    final router = container.read(routerProvider);

    // 1. 首次进入默认在 /welcome
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.welcome);
    expect(find.text('欢迎使用 OfferBird'), findsOneWidget);

    // 2. 点击开始使用后进入 /overview
    await t.tap(find.text('开始使用'));
    await t.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.overview);

    // 3. 切换底部 Tab 同步路径
    await t.tap(find.text('申请'));
    await t.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      AppRoutes.applications,
    );

    await t.tap(find.text('发现'));
    await t.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.discovery);

    await t.tap(find.text('我的'));
    await t.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.me);

    // 4. 跳转二级页面（已归档、回收站）并正确返回
    await t.drag(find.byType(ListView).first, const Offset(0, -450));
    await t.pumpAndSettle();
    await t.tap(find.text('已归档投递'));
    await t.pumpAndSettle();
    expect(find.text('暂无归档记录'), findsOneWidget);

    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.me);

    await t.tap(find.text('回收站'));
    await t.pumpAndSettle();
    expect(find.text('回收站为空'), findsOneWidget);

    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();

    // 5. 从「使用引导」可重新回到 /welcome
    await t.drag(find.byType(ListView).first, const Offset(0, -350));
    await t.pumpAndSettle();
    await t.tap(find.text('使用引导'));
    await t.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.welcome);
  });

  testWidgets('Timeline 返回强类型 TimelineResult 并触发归档', (t) async {
    t.view.physicalSize = const Size(520, 932);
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
    await container.read(board.notifier).replace([
      Application('字节跳动', '客户端开发', '北京', batches.first, [
        event('已投递', '已提交', '今天'),
      ]),
    ]);

    await t.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
    await t.pumpAndSettle();

    // 已完成引导直接落在 /overview
    final router = container.read(routerProvider);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.overview);

    // 切到申请 Tab -> 点进详情 -> 归档
    await t.tap(find.text('申请'));
    await t.pumpAndSettle();
    await t.tap(find.text('字节跳动'));
    await t.pumpAndSettle();
    expect(find.text('投递详情'), findsOneWidget);

    await t.ensureVisible(find.text('归档投递'));
    await t.tap(find.text('归档投递'));
    await t.pumpAndSettle();

    expect(find.text('已归档「字节跳动」'), findsOneWidget);
    expect(container.read(board).first.archived, isTrue);
  });
}
