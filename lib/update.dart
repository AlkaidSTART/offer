import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'model.dart';

/// Canonical GitHub Releases route for OfferBird updates.
const appReleasesUrl = 'https://github.com/AlkaidSTART/offerbird/releases';

/// GitHub REST API endpoint for fetching the latest published release.
const appLatestReleaseApiUrl =
    'https://api.github.com/repos/AlkaidSTART/offerbird/releases/latest';

const _definedAppVersion = String.fromEnvironment('APP_VERSION');

/// Current app version injected by CI via `--dart-define=APP_VERSION=...`,
/// falling back to `pubspec.yaml` default `1.0.0`.
const currentAppVersion = String.fromEnvironment(
  'APP_VERSION',
  defaultValue: '1.0.0',
);

/// Resolves the effective current app version.
///
/// Precedence:
/// 1. Explicit `--dart-define=APP_VERSION=...` (when non-empty)
/// 2. Runtime package version from `PackageInfo.fromPlatform().version`
/// 3. Fallback `'1.0.0'`
String resolveCurrentAppVersion({
  String? packageVersion,
  String definedVersion = _definedAppVersion,
}) {
  final defined = definedVersion.trim();
  if (defined.isNotEmpty) return defined;
  final pkg = packageVersion?.trim() ?? '';
  if (pkg.isNotEmpty) return pkg;
  return '1.0.0';
}

const _updateCacheKey = 'app.update.cache.v1';
const _dismissedVersionKey = 'app.update.dismissed.v1';
const _promptedVersionKey = 'app.update.prompted.v1';

/// Metadata describing a GitHub Release for OfferBird.
class AppRelease {
  final String tagName;
  final String name;
  final String body;
  final String htmlUrl;
  final DateTime? publishedAt;

  const AppRelease({
    required this.tagName,
    required this.name,
    required this.body,
    required this.htmlUrl,
    this.publishedAt,
  });

  /// Normalized version label starting with `v`, e.g. `v1.0.6`.
  String get displayVersion {
    final trimmed = tagName.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.startsWith('v') || trimmed.startsWith('V')
        ? 'v${trimmed.substring(1)}'
        : 'v$trimmed';
  }

  /// Target URL to open when updating. Always prefers the releases route.
  String get targetUrl {
    final uri = Uri.tryParse(htmlUrl.trim());
    if (uri != null &&
        uri.scheme == 'https' &&
        uri.host == 'github.com' &&
        uri.path.startsWith('/AlkaidSTART/offerbird/releases')) {
      return htmlUrl.trim();
    }
    return appReleasesUrl;
  }

  /// First non-empty summary line extracted from release notes.
  String get summaryLine {
    for (final raw in body.split('\n')) {
      final line = raw
          .trim()
          .replaceFirst(RegExp(r'^#{1,6}\s*'), '')
          .replaceFirst(RegExp(r'^[-*•]\s*'), '')
          .trim();
      if (line.isNotEmpty) return line;
    }
    return '前往 GitHub Releases 获取最新安装包与更新内容';
  }

  Map<String, dynamic> toJson() => {
    'tagName': tagName,
    'name': name,
    'body': body,
    'htmlUrl': htmlUrl,
    'publishedAt': publishedAt?.toIso8601String(),
  };

  factory AppRelease.fromJson(Map<String, dynamic> m) => AppRelease(
    tagName: (m['tagName'] ?? m['tag_name'] ?? '').toString().trim(),
    name: (m['name'] ?? '').toString().trim(),
    body: (m['body'] ?? '').toString().trim(),
    htmlUrl: (m['htmlUrl'] ?? m['html_url'] ?? appReleasesUrl)
        .toString()
        .trim(),
    publishedAt: DateTime.tryParse(
      (m['publishedAt'] ?? m['published_at'] ?? '').toString(),
    ),
  );
}

/// Immutable state for optimistic update detection and prompt visibility.
class AppUpdateState {
  final String currentVersion;
  final AppRelease? latest;
  final bool checking;
  final String? dismissedVersion;
  final String? promptedVersion;
  final DateTime? lastCheckedAt;
  final String? error;

  const AppUpdateState({
    this.currentVersion = currentAppVersion,
    this.latest,
    this.checking = false,
    this.dismissedVersion,
    this.promptedVersion,
    this.lastCheckedAt,
    this.error,
  });

  /// Whether [latest] is strictly newer than [currentVersion].
  bool get hasUpdate {
    final rel = latest;
    if (rel == null || rel.tagName.isEmpty) return false;
    return isVersionNewer(rel.tagName, currentVersion);
  }

  /// Whether inline update banners should be visible (optimistically hidden once dismissed).
  bool get showBanner {
    if (!hasUpdate) return false;
    final tag = latest!.tagName;
    return dismissedVersion != tag;
  }

  /// Whether a gentle one-time floating notice should appear for this newly discovered version.
  bool get shouldShowFloatingPrompt {
    if (!showBanner) return false;
    final tag = latest!.tagName;
    return promptedVersion != tag;
  }

  /// Normalized current version label, e.g. `v1.0.0`.
  String get currentDisplayVersion {
    final v = currentVersion.trim();
    if (v.isEmpty) return 'v1.0.0';
    return v.startsWith('v') || v.startsWith('V')
        ? 'v${v.substring(1)}'
        : 'v$v';
  }

  AppUpdateState copyWith({
    String? currentVersion,
    AppRelease? latest,
    bool clearLatest = false,
    bool? checking,
    String? dismissedVersion,
    bool clearDismissed = false,
    String? promptedVersion,
    DateTime? lastCheckedAt,
    String? error,
    bool clearError = false,
  }) => AppUpdateState(
    currentVersion: currentVersion ?? this.currentVersion,
    latest: clearLatest ? null : (latest ?? this.latest),
    checking: checking ?? this.checking,
    dismissedVersion: clearDismissed
        ? null
        : (dismissedVersion ?? this.dismissedVersion),
    promptedVersion: promptedVersion ?? this.promptedVersion,
    lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Compares semantic version strings such as `v1.0.6`, `1.0.10`, `v1.0.0-build.5`.
/// Returns true when [candidate] is strictly newer than [current].
bool isVersionNewer(String candidate, String current) {
  final a = _parseVersion(candidate);
  final b = _parseVersion(current);
  final maxLen = a.core.length > b.core.length ? a.core.length : b.core.length;
  for (var i = 0; i < maxLen; i++) {
    final av = i < a.core.length ? a.core[i] : 0;
    final bv = i < b.core.length ? b.core[i] : 0;
    if (av != bv) return av > bv;
  }
  // If core numbers match: stable release is newer than prerelease/build tag.
  if (a.pre.isEmpty && b.pre.isNotEmpty) return true;
  if (a.pre.isNotEmpty && b.pre.isEmpty) return false;
  if (a.pre.isNotEmpty && b.pre.isNotEmpty) {
    final preMax = a.pre.length > b.pre.length ? a.pre.length : b.pre.length;
    for (var i = 0; i < preMax; i++) {
      if (i >= a.pre.length) return false;
      if (i >= b.pre.length) return true;
      final ap = a.pre[i];
      final bp = b.pre[i];
      final an = int.tryParse(ap);
      final bn = int.tryParse(bp);
      if (an != null && bn != null) {
        if (an != bn) return an > bn;
      } else {
        final cmp = ap.compareTo(bp);
        if (cmp != 0) return cmp > 0;
      }
    }
  }
  return false;
}

({List<int> core, List<String> pre}) _parseVersion(String raw) {
  var cleaned = raw.trim();
  if (cleaned.startsWith('v') || cleaned.startsWith('V')) {
    cleaned = cleaned.substring(1);
  }
  // Drop build metadata after '+'
  final plusIdx = cleaned.indexOf('+');
  if (plusIdx != -1) {
    cleaned = cleaned.substring(0, plusIdx);
  }
  String corePart = cleaned;
  String prePart = '';
  final dashIdx = cleaned.indexOf('-');
  if (dashIdx != -1) {
    corePart = cleaned.substring(0, dashIdx);
    prePart = cleaned.substring(dashIdx + 1);
  }
  final core = corePart
      .split('.')
      .map((s) => int.tryParse(s.trim()) ?? 0)
      .toList();
  final pre = prePart.isEmpty
      ? const <String>[]
      : prePart.split('.').where((s) => s.isNotEmpty).toList();
  return (core: core, pre: pre);
}

/// Dio client for checking GitHub Releases. Overridable in tests.
final updateDio = Provider<Dio>(
  (ref) => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 10),
      responseType: ResponseType.plain,
      headers: {
        'Accept': 'application/vnd.github+json',
        'X-GitHub-Api-Version': '2022-11-28',
      },
    ),
  ),
);

/// Current app version provider. Overridable in tests.
final appVersionProvider = Provider<String>((ref) => currentAppVersion);

/// Whether to automatically check for updates on launch.
/// Disabled in debug mode so local development builds aren't interrupted by release prompts.
final updateAutoCheckProvider = Provider<bool>((ref) => !kDebugMode);

/// URL opener function. Overridable in tests.
final releaseUrlLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);

final appUpdateProvider = NotifierProvider<AppUpdateNotifier, AppUpdateState>(
  AppUpdateNotifier.new,
);

class AppUpdateNotifier extends Notifier<AppUpdateState> {
  bool _bootstrapped = false;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  AppUpdateState build() {
    final currentVersion = ref.read(appVersionProvider);
    final initial = _loadCache(currentVersion);
    if (!_bootstrapped && ref.read(updateAutoCheckProvider) && !_isWidgetTest) {
      _bootstrapped = true;
      Future.microtask(() => checkForUpdates(silent: true));
    }
    return initial;
  }

  AppUpdateState _loadCache(String currentVersion) {
    final prefs = ref.read(storage);
    final dismissed = prefs?.getString(_dismissedVersionKey);
    final prompted = prefs?.getString(_promptedVersionKey);
    final raw = prefs?.getString(_updateCacheKey);
    AppRelease? cachedRelease;
    DateTime? lastCheckedAt;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          if (map['latest'] is Map) {
            cachedRelease = AppRelease.fromJson(
              Map<String, dynamic>.from(map['latest'] as Map),
            );
          }
          lastCheckedAt = DateTime.tryParse(
            (map['lastCheckedAt'] ?? '').toString(),
          );
        }
      } catch (_) {}
    }
    return AppUpdateState(
      currentVersion: currentVersion,
      latest: cachedRelease,
      dismissedVersion: dismissed,
      promptedVersion: prompted,
      lastCheckedAt: lastCheckedAt,
    );
  }

  Future<void> _saveCache(AppRelease? latest, DateTime checkedAt) async {
    final prefs = ref.read(storage);
    if (prefs == null) return;
    await prefs.setString(
      _updateCacheKey,
      jsonEncode({
        'latest': latest?.toJson(),
        'lastCheckedAt': checkedAt.toIso8601String(),
      }),
    );
  }

  /// Checks GitHub Releases for a newer version.
  /// When [silent] is true, network errors are swallowed so the user is never interrupted.
  Future<bool> checkForUpdates({bool silent = false}) async {
    if (state.checking) return state.hasUpdate;
    state = state.copyWith(checking: true, clearError: true);

    try {
      final dio = ref.read(updateDio);
      final resp = await dio.get<String>(appLatestReleaseApiUrl);
      final body = resp.data;
      if (body == null || body.isEmpty) {
        throw const FormatException('Empty release response');
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map) {
        throw const FormatException('Invalid release payload');
      }
      final release = AppRelease.fromJson(Map<String, dynamic>.from(decoded));
      if (release.tagName.isEmpty) {
        throw const FormatException('Missing tag_name');
      }
      final now = DateTime.now();
      state = state.copyWith(
        latest: release,
        checking: false,
        lastCheckedAt: now,
        clearError: true,
      );
      await _saveCache(release, now);
      return state.hasUpdate;
    } catch (_) {
      state = state.copyWith(
        checking: false,
        error: silent ? null : '暂时无法连接 GitHub，可直接前往 Releases 查看',
      );
      return false;
    }
  }

  /// Optimistically dismisses the banner for the currently discovered version.
  void dismissCurrentUpdate() {
    final tag = state.latest?.tagName;
    if (tag == null || tag.isEmpty) return;
    state = state.copyWith(dismissedVersion: tag, promptedVersion: tag);
    unawaited(ref.read(storage)?.setString(_dismissedVersionKey, tag));
    unawaited(ref.read(storage)?.setString(_promptedVersionKey, tag));
  }

  /// Marks the floating auto-prompt as shown for the currently discovered version
  /// without dismissing the inline banner.
  void markFloatingPromptShown() {
    final tag = state.latest?.tagName;
    if (tag == null || tag.isEmpty) return;
    if (state.promptedVersion == tag) return;
    state = state.copyWith(promptedVersion: tag);
    unawaited(ref.read(storage)?.setString(_promptedVersionKey, tag));
  }

  /// Opens the GitHub Releases page (or the specific release URL under it).
  Future<bool> openReleasesPage({bool preferLatestUrl = false}) async {
    final target = preferLatestUrl && state.latest != null
        ? state.latest!.targetUrl
        : appReleasesUrl;
    final uri = Uri.tryParse(target);
    if (uri == null) return false;
    try {
      final launcher = ref.read(releaseUrlLauncherProvider);
      return await launcher(uri);
    } catch (_) {
      return false;
    }
  }
}
