import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offer/catalog.dart';
import 'package:offer/model.dart';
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
}
