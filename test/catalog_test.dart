import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/catalog.dart';
import 'package:offerbird/home/discovery_tab.dart';
import 'package:offerbird/model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAdapter implements HttpClientAdapter {
  final Map<String, String> responses;
  final List<String> requested = [];

  _FakeAdapter(this.responses);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final url = options.uri.toString();
    requested.add(url);
    final body = responses[url];
    if (body == null) {
      return ResponseBody.fromString('Not Found', 404);
    }
    return ResponseBody.fromString(
      body,
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json; charset=utf-8'],
      },
    );
  }
}

void main() {
  test('catalog fetches manifest and jobs, caches locally, and falls back', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final fallbackBase = defaultCatalogMirrors[1];
    final adapter = _FakeAdapter({
      '$fallbackBase/manifest.json': jsonEncode({
        'schemaVersion': 1,
        'version': '2026.12.24.0815',
        'generatedAt': '2026-12-24T00:15:00Z',
        'jobsFile': 'jobs.json',
        'newsFile': 'news.json',
      }),
      '$fallbackBase/jobs.json': jsonEncode([
        {
          'id': 'tencent_join:1',
          'source': 'tencent_join',
          'sourceName': '腾讯校招',
          'company': '腾讯',
          'role': 'AI全栈工程师',
          'city': '深圳',
          'cities': ['深圳', '北京'],
          'kind': '校招',
          'category': '技术',
          'salary': '25-35k',
          'url': 'https://join.qq.com/post_detail.html?postid=1',
          'duties': '负责 AI 平台研发',
          'requirements': '应届毕业生',
          'updatedAt': DateTime.now().toIso8601String().substring(0, 10),
        },
        {
          'id': 'old:1',
          'source': 'liepin',
          'sourceName': '猎聘',
          'company': '旧公司',
          'role': '过期岗位',
          'city': '北京',
          'cities': ['北京'],
          'kind': '社招',
          'category': '技术',
          'url': 'https://www.liepin.com/job/1.shtml',
          'duties': '',
          'requirements': '',
          'updatedAt': '2020-01-01',
        },
      ]),
      '$fallbackBase/news.json': jsonEncode([
        {
          'company': '腾讯',
          'title': '2027 春招正式启动',
          'summary': '覆盖技术、产品、设计岗位',
          'date': '2026-12-24',
          'url': 'https://join.qq.com/',
        },
      ]),
    });

    final dio = Dio(BaseOptions(responseType: ResponseType.plain))
      ..httpClientAdapter = adapter;

    final container = ProviderContainer(
      overrides: [
        storage.overrideWithValue(prefs),
        catalogDio.overrideWithValue(dio),
        catalogAutoFetch.overrideWithValue(false),
      ],
    );
    addTearDown(container.dispose);

    final ok = await container.read(catalog.notifier).refresh();
    expect(ok, isTrue);

    final state = container.read(catalog);
    expect(state.version, '2026.12.24.0815');
    expect(state.items, hasLength(1));
    expect(state.jobs.first, ('腾讯', 'AI全栈工程师', '深圳', '校招'));
    expect(state.detailFor(state.jobs.first)?.url, 'https://join.qq.com/post_detail.html?postid=1');
    expect(state.news, hasLength(1));

    // Verify a new container restores from SharedPreferences cache without network.
    final container2 = ProviderContainer(
      overrides: [
        storage.overrideWithValue(prefs),
        catalogAutoFetch.overrideWithValue(false),
      ],
    );
    addTearDown(container2.dispose);
    final cached = container2.read(catalog);
    expect(cached.items, hasLength(1));
    expect(cached.version, '2026.12.24.0815');
    expect(cached.news, hasLength(1));
  });

  test('CatalogJob.platform resolves sourceName or maps source id', () {
    const withName = CatalogJob(
      id: 'liepin:1',
      source: 'liepin',
      sourceName: '猎聘',
      company: '测试公司',
      role: '后端工程师',
      city: '北京',
      cities: ['北京'],
      kind: '社招',
      category: '技术',
      url: 'https://www.liepin.com/job/1.shtml',
      duties: '',
      requirements: '',
      updatedAt: '2026-12-25',
    );
    const mapped = CatalogJob(
      id: 'bytedance:1',
      source: 'bytedance',
      company: '字节跳动',
      role: 'Flutter 工程师',
      city: '上海',
      cities: ['上海'],
      kind: '校招',
      category: '技术',
      url: 'https://jobs.bytedance.com/',
      duties: '',
      requirements: '',
      updatedAt: '2026-12-25',
    );
    expect(withName.platform, '猎聘');
    expect(mapped.platform, '字节跳动官网');
  });

  testWidgets('DiscoveryTab filters jobs by platform', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final today = DateTime.now().toIso8601String().substring(0, 10);
    SharedPreferences.setMockInitialValues({
      'catalog.cache.v1': jsonEncode({
        'version': '2026.12.25.0000',
        'generatedAt': '${today}T00:00:00Z',
        'jobs': [
          {
            'id': 'nowcoder:1',
            'source': 'nowcoder',
            'sourceName': '牛客',
            'company': '公司A',
            'role': '客户端开发工程师',
            'city': '北京',
            'cities': ['北京'],
            'kind': '校招',
            'category': '技术',
            'url': 'https://www.nowcoder.com/jobs/detail/1',
            'duties': '',
            'requirements': '',
            'updatedAt': today,
          },
          {
            'id': 'bytedance:2',
            'source': 'bytedance',
            'company': '字节跳动',
            'role': '前端开发工程师',
            'city': '上海',
            'cities': ['上海'],
            'kind': '社招',
            'category': '技术',
            'url': 'https://jobs.bytedance.com/experienced/position/2/detail',
            'duties': '',
            'requirements': '',
            'updatedAt': today,
          },
        ],
        'news': [],
      }),
    });
    final prefs = await SharedPreferences.getInstance();

    String selectedPlatform = '平台';
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          storage.overrideWithValue(prefs),
          catalogAutoFetch.overrideWithValue(false),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => DiscoveryTab(
                searchQuery: '',
                recommended: false,
                city: '城市',
                kind: '类型',
                platform: selectedPlatform,
                saved: const {},
                searchField: const SizedBox.shrink(),
                onRecommendedChanged: (_) {},
                onCityChanged: (_) {},
                onKindChanged: (_) {},
                onPlatformChanged: (p) => setState(() => selectedPlatform = p),
                onBookmark: (_) {},
                favoriteButton: (_) => const SizedBox.shrink(),
                onShowJob: (_) {},
                onEdit: ({job, target, presetCompany, presetLink}) {},
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();

    expect(find.text('客户端开发工程师'), findsOneWidget);
    expect(find.text('前端开发工程师'), findsOneWidget);

    // Open platform chooser and select 牛客.
    await t.ensureVisible(find.text('平台'));
    await t.pumpAndSettle();
    await t.tap(find.text('平台'));
    await t.pumpAndSettle();
    expect(find.text('招聘平台'), findsOneWidget);
    expect(find.text('牛客'), findsWidgets);
    expect(find.text('字节跳动官网'), findsOneWidget);

    await t.tap(find.text('牛客').first);
    await t.pumpAndSettle();

    expect(find.text('客户端开发工程师'), findsOneWidget);
    expect(find.text('前端开发工程师'), findsNothing);

    // Switch to 字节跳动官网.
    await t.tap(find.text('牛客').first);
    await t.pumpAndSettle();
    await t.tap(find.text('字节跳动官网').first);
    await t.pumpAndSettle();

    expect(find.text('客户端开发工程师'), findsNothing);
    expect(find.text('前端开发工程师'), findsOneWidget);

    // Reset back to all platforms.
    await t.tap(find.text('字节跳动官网').first);
    await t.pumpAndSettle();
    await t.tap(find.text('平台').first);
    await t.pumpAndSettle();

    expect(find.text('客户端开发工程师'), findsOneWidget);
    expect(find.text('前端开发工程师'), findsOneWidget);
  });

  test('v2 manifest fetches only selected category shards and lazy-loads details', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final base = defaultCatalogMirrors.first;

    final adapter = _FakeAdapter({
      '$base/manifest.json': jsonEncode({
        'schemaVersion': 2,
        'version': '2026.12.25.0800',
        'generatedAt': '2026-12-25T00:00:00Z',
        'totalJobs': 2,
        'newsFile': 'news.json',
        'categories': [
          {
            'id': 'media',
            'name': '剪辑与内容传媒',
            'file': 'categories/media.json',
            'count': 1,
            'sha256': 'sha-media-1',
          },
          {
            'id': 'backend',
            'name': '后端开发',
            'file': 'categories/backend.json',
            'count': 1,
            'sha256': 'sha-backend-1',
          },
        ],
        'sources': [
          {
            'id': 'liepin',
            'name': '猎聘',
            'file': 'sources/liepin.json',
            'count': 1,
            'sha256': 'sha-src-liepin',
          },
        ],
      }),
      '$base/news.json': jsonEncode([]),
      '$base/categories/media.json': jsonEncode([
        {
          'id': 'liepin:100',
          'source': 'liepin',
          'sourceName': '猎聘',
          'company': '某传媒公司',
          'role': '短视频剪辑师',
          'city': '上海',
          'cities': ['上海'],
          'kind': '社招',
          'category': '传媒',
          'track': 'media',
          'trackName': '剪辑与内容传媒',
          'salary': '10-15k',
          'url': 'https://www.liepin.com/job/100.shtml',
          'updatedAt': today,
          'hasDetail': true,
        },
      ]),
      '$base/categories/backend.json': jsonEncode([
        {
          'id': 'bytedance:200',
          'source': 'bytedance',
          'sourceName': '字节跳动官网',
          'company': '字节跳动',
          'role': 'Go 后端开发工程师',
          'city': '北京',
          'cities': ['北京'],
          'kind': '社招',
          'category': '研发',
          'track': 'backend',
          'trackName': '后端开发',
          'url': 'https://jobs.bytedance.com/experienced/position/200/detail',
          'updatedAt': today,
          'hasDetail': true,
        },
      ]),
      '$base/sources/liepin.json': jsonEncode([
        {
          'id': 'liepin:100',
          'source': 'liepin',
          'sourceName': '猎聘',
          'company': '某传媒公司',
          'role': '短视频剪辑师',
          'city': '上海',
          'cities': ['上海'],
          'kind': '社招',
          'category': '传媒',
          'track': 'media',
          'trackName': '剪辑与内容传媒',
          'salary': '10-15k',
          'url': 'https://www.liepin.com/job/100.shtml',
          'duties': '负责短视频剪辑与调色',
          'requirements': '熟练使用 PR / 达芬奇',
          'updatedAt': today,
        },
      ]),
    });

    final dio = Dio(BaseOptions(responseType: ResponseType.plain))
      ..httpClientAdapter = adapter;

    final container = ProviderContainer(
      overrides: [
        storage.overrideWithValue(prefs),
        catalogDio.overrideWithValue(dio),
        catalogAutoFetch.overrideWithValue(false),
      ],
    );
    addTearDown(container.dispose);

    // 1. No tracks selected yet -> only manifest + news fetched, zero category shards downloaded.
    final ok = await container.read(catalog.notifier).refresh();
    expect(ok, isTrue);
    expect(container.read(catalog).items, isEmpty);
    expect(container.read(catalog).categoryCounts['media'], 1);
    expect(
      adapter.requested.any((u) => u.contains('categories/')),
      isFalse,
    );

    // 2. User picks 'media' -> only categories/media.json is fetched, NOT backend.json.
    await container.read(catalog.notifier).ensureTracks({'media'});
    expect(container.read(catalog).items, hasLength(1));
    expect(container.read(catalog).items.first.role, '短视频剪辑师');
    expect(
      adapter.requested.any((u) => u.contains('categories/media.json')),
      isTrue,
    );
    expect(
      adapter.requested.any((u) => u.contains('categories/backend.json')),
      isFalse,
    );
    expect(container.read(catalog).items.first.needsDetailFetch, isTrue);

    // 3. Open job detail -> lazy-loads sources/liepin.json and merges duties/requirements.
    final loaded = await container
        .read(catalog.notifier)
        .ensureDetail(container.read(catalog).items.first);
    expect(loaded, isTrue);
    final updated = container.read(catalog).items.first;
    expect(updated.duties, '负责短视频剪辑与调色');
    expect(updated.requirements, '熟练使用 PR / 达芬奇');
    expect(updated.needsDetailFetch, isFalse);
  });
}
