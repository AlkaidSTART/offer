import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offerbird/model.dart';
import 'package:offerbird/update.dart';
import 'package:offerbird/update_widgets.dart';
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
  test('resolveCurrentAppVersion prefers explicit define, then package version, then fallback', () {
    expect(
      resolveCurrentAppVersion(
        packageVersion: '1.0.8',
        definedVersion: '1.0.9',
      ),
      '1.0.9',
    );
    expect(
      resolveCurrentAppVersion(
        packageVersion: '1.0.8',
        definedVersion: '',
      ),
      '1.0.8',
    );
    expect(
      resolveCurrentAppVersion(
        packageVersion: '  ',
        definedVersion: '  ',
      ),
      '1.0.0',
    );
    expect(
      resolveCurrentAppVersion(
        packageVersion: null,
        definedVersion: '',
      ),
      '1.0.0',
    );
  });

  test('isVersionNewer compares semver and build tags accurately', () {
    expect(isVersionNewer('v1.0.6', '1.0.0'), isTrue);
    expect(isVersionNewer('v1.0.10', '1.0.6'), isTrue);
    expect(isVersionNewer('1.1.0', '1.0.99'), isTrue);
    expect(isVersionNewer('v2.0.0', '1.9.9'), isTrue);
    expect(isVersionNewer('v1.0.0', 'v1.0.0-build.5'), isTrue);
    expect(isVersionNewer('v1.0.0-build.6', 'v1.0.0-build.5'), isTrue);

    expect(isVersionNewer('v1.0.6', '1.0.6'), isFalse);
    expect(isVersionNewer('1.0.5', '1.0.6'), isFalse);
    expect(isVersionNewer('v1.0.0-build.5', '1.0.0'), isFalse);
  });

  test('AppUpdateNotifier fetches GitHub release, caches, dismisses, and opens releases route', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final adapter = _FakeAdapter({
      appLatestReleaseApiUrl: jsonEncode({
        'tag_name': 'v1.0.8',
        'name': 'OfferBird v1.0.8',
        'body': '## 更新内容\n- 新增乐观更新提示\n- 优化看板流畅度',
        'html_url': 'https://github.com/AlkaidSTART/offerbird/releases/tag/v1.0.8',
        'published_at': '2026-12-25T03:00:00Z',
      }),
    });
    final dio = Dio(BaseOptions(responseType: ResponseType.plain))
      ..httpClientAdapter = adapter;

    final launched = <Uri>[];
    final container = ProviderContainer(
      overrides: [
        storage.overrideWithValue(prefs),
        updateDio.overrideWithValue(dio),
        appVersionProvider.overrideWithValue('1.0.6'),
        updateAutoCheckProvider.overrideWithValue(false),
        releaseUrlLauncherProvider.overrideWithValue((uri) async {
          launched.add(uri);
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);

    final hasUpdate = await container
        .read(appUpdateProvider.notifier)
        .checkForUpdates();
    expect(hasUpdate, isTrue);

    final state = container.read(appUpdateProvider);
    expect(state.hasUpdate, isTrue);
    expect(state.showBanner, isTrue);
    expect(state.shouldShowFloatingPrompt, isTrue);
    expect(state.latest?.displayVersion, 'v1.0.8');
    expect(state.latest?.summaryLine, '更新内容');

    // Open canonical releases route
    final opened = await container
        .read(appUpdateProvider.notifier)
        .openReleasesPage();
    expect(opened, isTrue);
    expect(launched.single.toString(), appReleasesUrl);

    // Optimistic dismiss hides banner immediately and persists
    container.read(appUpdateProvider.notifier).dismissCurrentUpdate();
    expect(container.read(appUpdateProvider).showBanner, isFalse);

    // Restoring from cache in a fresh container preserves cached release & dismissal
    final container2 = ProviderContainer(
      overrides: [
        storage.overrideWithValue(prefs),
        updateDio.overrideWithValue(dio),
        appVersionProvider.overrideWithValue('1.0.6'),
        updateAutoCheckProvider.overrideWithValue(false),
      ],
    );
    addTearDown(container2.dispose);
    final restored = container2.read(appUpdateProvider);
    expect(restored.hasUpdate, isTrue);
    expect(restored.showBanner, isFalse);
    expect(restored.latest?.displayVersion, 'v1.0.8');
  });

  testWidgets('UpdateBanner, UpdateSettingsTile, and UpdateSheet flow', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final adapter = _FakeAdapter({
      appLatestReleaseApiUrl: jsonEncode({
        'tag_name': 'v1.0.9',
        'name': 'OfferBird v1.0.9',
        'body': '- 修复已知问题\n- 新增更新提醒组件',
        'html_url': 'https://github.com/AlkaidSTART/offerbird/releases/tag/v1.0.9',
        'published_at': '2026-12-25T08:00:00Z',
      }),
    });
    final dio = Dio(BaseOptions(responseType: ResponseType.plain))
      ..httpClientAdapter = adapter;

    final launched = <Uri>[];
    late ProviderContainer container;

    await t.pumpWidget(
      ProviderScope(
        overrides: [
          storage.overrideWithValue(prefs),
          updateDio.overrideWithValue(dio),
          appVersionProvider.overrideWithValue('1.0.0'),
          updateAutoCheckProvider.overrideWithValue(false),
          releaseUrlLauncherProvider.overrideWithValue((uri) async {
            launched.add(uri);
            return true;
          }),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context);
                return const Column(
                  children: [
                    UpdateBanner(),
                    UpdateSettingsTile(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();

    // Initially no update cached -> banner is hidden
    expect(find.text('发现新版本'), findsNothing);
    expect(find.text('检查更新'), findsOneWidget);

    // Trigger check
    await t.runAsync(
      () => container.read(appUpdateProvider.notifier).checkForUpdates(),
    );
    await t.pumpAndSettle();

    // Banner and tile badge appear optimistically
    expect(find.text('发现新版本'), findsOneWidget);
    expect(find.text('v1.0.9'), findsOneWidget);
    expect(find.text('新 v1.0.9'), findsOneWidget);

    // Tapping '更新内容' opens detail bottom sheet
    await t.tap(find.text('更新内容'));
    await t.pumpAndSettle();
    expect(find.text('OfferBird v1.0.9'), findsOneWidget);
    expect(find.text('v1.0.0 → v1.0.9'), findsOneWidget);
    expect(find.text(appReleasesUrl), findsOneWidget);

    // Tapping primary CTA launches GitHub Releases URL
    await t.tap(find.text('前往 GitHub Releases 更新'));
    await t.pumpAndSettle();
    expect(launched.single.toString(), appReleasesUrl);

    // Dismiss banner via close icon
    await t.tap(find.byTooltip('暂不提示'));
    await t.pumpAndSettle();
    expect(find.text('发现新版本'), findsNothing);
  });
}
