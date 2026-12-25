import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/catalog.dart';
import 'package:offerbird/discovery.dart';
import 'package:offerbird/home/discovery_tab.dart';
import 'package:offerbird/home/overview_tab.dart';
import 'package:offerbird/model.dart';
import 'package:offerbird/motion.dart';
import 'package:offerbird/pages/archive_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StaticCatalogNotifier extends CatalogNotifier {
  final CatalogState initial;
  _StaticCatalogNotifier(this.initial);

  @override
  CatalogState build() => initial;
}

void main() {
  testWidgets('DiscoveryTab virtualizes 500 jobs with SliverPrototypeExtentList', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final items = [
      for (var i = 0; i < 500; i++)
        CatalogJob(
          id: 'job-$i',
          company: '测试公司$i',
          role: '后端开发工程师 #$i',
          city: '杭州',
          cities: const ['杭州'],
          kind: '社招',
          category: '后端开发',
          duties: '',
          requirements: '',
          url: '',
          updatedAt: '2026-12-25',
          salary: '15-25k',
          source: 'zhaopin',
          track: 'backend',
        ),
    ];

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          storage.overrideWithValue(prefs),
          catalog.overrideWith(
            () => _StaticCatalogNotifier(CatalogState(items: items)),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: DiscoveryTab(
              searchQuery: '',
              recommended: false,
              city: '城市',
              kind: '类型',
              platform: '平台',
              saved: const {},
              searchField: const SizedBox.shrink(),
              onRecommendedChanged: (_) {},
              onCityChanged: (_) {},
              onKindChanged: (_) {},
              onPlatformChanged: (_) {},
              onBookmark: (_) {},
              favoriteButton: (_) => const Icon(Icons.bookmark_border_rounded),
              onShowJob: (_) {},
              onEdit: ({job, target, presetCompany, presetLink}) {},
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(find.byType(SliverPrototypeExtentList), findsOneWidget);
    expect(find.text('后端开发工程师 #0'), findsOneWidget);
    expect(find.text('后端开发工程师 #499'), findsNothing);

    final renderedRows = find.byWidgetPredicate(
      (w) => w is Text && (w.data?.startsWith('后端开发工程师 #') ?? false),
    );
    expect(renderedRows.evaluate().length, lessThan(35));

    await t.scrollUntilVisible(
      find.text('后端开发工程师 #499'),
      800,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 80,
    );
    await t.pumpAndSettle();
    expect(find.text('后端开发工程师 #499'), findsOneWidget);
  });

  testWidgets('Favorites and ArchivePage virtualize large lists', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final archived = [
      for (var i = 0; i < 200; i++)
        Application(
          '归档公司$i',
          '开发工程师',
          '北京',
          batches.first,
          [event('已投递', '已投递', '今天')],
          archived: true,
        ),
    ];
    SharedPreferences.setMockInitialValues({
      'ui.preview.v1': jsonEncode(archived),
    });
    final prefs = await SharedPreferences.getInstance();

    final savedJobs = {
      for (var i = 0; i < 200; i++) ('收藏公司$i', '收藏岗位 #$i', '上海', '社招'),
    };

    await t.pumpWidget(
      ProviderScope(
        overrides: [storage.overrideWithValue(prefs)],
        child: MaterialApp(home: Favorites(savedJobs, (_) {})),
      ),
    );
    await t.pumpAndSettle();

    final renderedFavs = find.byWidgetPredicate(
      (w) => w is Text && (w.data?.startsWith('收藏岗位 #') ?? false),
    );
    expect(renderedFavs.evaluate().length, lessThan(35));

    await t.pumpWidget(
      ProviderScope(
        overrides: [storage.overrideWithValue(prefs)],
        child: const MaterialApp(home: ArchivePage()),
      ),
    );
    await t.pumpAndSettle();

    final renderedArchived = find.byWidgetPredicate(
      (w) => w is Text && (w.data?.startsWith('归档公司') ?? false),
    );
    expect(renderedArchived.evaluate().length, lessThan(35));
  });

  testWidgets('OverviewTab recent applications collapse and expand with iOS spring', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final apps = [
      Application(
        '字节跳动',
        '客户端开发',
        '北京',
        batches.first,
        [event('面试中', '一面', '今天')],
      ),
      Application(
        '腾讯',
        '后端开发',
        '深圳',
        batches.first,
        [event('已投递', '已投递', '昨天')],
      ),
      Application(
        '美团',
        '前端开发',
        '上海',
        batches.first,
        [event('笔试', '笔试', '2 天前')],
      ),
    ];

    Widget buildOverview() => ProviderScope(
      overrides: [storage.overrideWithValue(prefs)],
      child: MaterialApp(
        home: Scaffold(
          body: OverviewTab(
            all: apps,
            batchButton: const SizedBox.shrink(),
            onSelectTab: (_) {},
            onEdit: ({old, target}) {},
            onOpenTimeline: (_) {},
          ),
        ),
      ),
    );

    await t.pumpWidget(buildOverview());
    await t.pumpAndSettle();

    expect(find.byType(IosCollapsible), findsOneWidget);
    expect(find.byType(IosDisclosureChevron), findsOneWidget);
    expect(find.text('字节跳动'), findsOneWidget);
    expect(find.text('3 条'), findsNothing);

    // Tap to collapse recent applications
    await t.tap(find.byKey(const ValueKey('overview-recent-toggle')));
    await t.pumpAndSettle();

    expect(find.text('字节跳动'), findsNothing);
    expect(find.text('3 条'), findsOneWidget);
    expect(prefs.getBool('ui.overview.recentOpen'), isFalse);

    // Rebuild (e.g. switching tabs and returning) should keep collapsed state
    await t.pumpWidget(buildOverview());
    await t.pumpAndSettle();
    expect(find.text('字节跳动'), findsNothing);
    expect(find.text('3 条'), findsOneWidget);

    // Tap again to expand
    await t.tap(find.byKey(const ValueKey('overview-recent-toggle')));
    await t.pumpAndSettle();

    expect(find.text('字节跳动'), findsOneWidget);
    expect(find.text('3 条'), findsNothing);
    expect(prefs.getBool('ui.overview.recentOpen'), isTrue);
  });
}
