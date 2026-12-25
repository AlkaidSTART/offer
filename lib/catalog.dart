import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'model.dart';

const defaultCatalogMirrors = [
  'https://cdn.jsdelivr.net/gh/AlkaidSTART/offerbird@data',
  'https://raw.githubusercontent.com/AlkaidSTART/offerbird/data',
];

const _catalogCacheKey = 'catalog.cache.v2';
const _legacyCatalogCacheKey = 'catalog.cache.v1';
const _supportedSchemaVersion = 2;
const _maxJobAgeDays = 30;

class JobTrackMeta {
  final String id;
  final String name;
  final String hint;

  const JobTrackMeta(this.id, this.name, this.hint);
}

const jobTracks = <JobTrackMeta>[
  JobTrackMeta('backend', '后端开发', 'Java / Go / C++ / Python / 架构'),
  JobTrackMeta('frontend', '前端与客户端', 'Web / iOS / Android / Flutter / 游戏'),
  JobTrackMeta('ai', '算法与 AI', '大模型 / 机器学习 / NLP / CV / 推荐'),
  JobTrackMeta('data', '数据与运维安全', '数据分析 / 数仓 / SRE / 运维 / 安全'),
  JobTrackMeta('qa', '测试与质保', '测试开发 / 软件测试 / QA / 品控'),
  JobTrackMeta('hardware', '硬件与制造', '硬件 / 嵌入式 / 芯片 / 机械 / 工程'),
  JobTrackMeta('product', '产品与策划', '产品经理 / 策略产品 / 项目 / 游戏策划'),
  JobTrackMeta('design', '设计与美术', 'UI / UX / 平面视觉 / 3D / 原画美术'),
  JobTrackMeta('media', '剪辑与内容传媒', '视频剪辑 / 后期 / 编导 / 文案 / 直播'),
  JobTrackMeta('ops', '运营与市场', '运营 / 市场推广 / 电商 / 品牌公关'),
  JobTrackMeta('sales', '销售与客服', '销售 / 商务 BD / 客户经理 / 客服售后'),
  JobTrackMeta('admin', '职能与综合', '人事 / 行政 / 财务 / 供应链 / 教育金融'),
];

final Map<String, JobTrackMeta> jobTrackById = {
  for (final t in jobTracks) t.id: t,
};

Set<String> selectedTracksFromSettings(Map settingsMap) {
  final prefs = settingsMap['prefs'];
  if (prefs is! Map) return const {};
  final raw = prefs['tracks'];
  if (raw is List) {
    return {
      for (final item in raw)
        if (jobTrackById.containsKey(item.toString())) item.toString(),
    };
  }
  return const {};
}

const _sourceDisplayNames = {
  'tencent_careers': '腾讯社招',
  'tencent_join': '腾讯校招',
  'bytedance': '字节跳动官网',
  'netease': '网易官网',
  'meituan': '美团官网',
  'baidu': '百度官网',
  'liepin': '猎聘',
  'zhaopin': '智联招聘',
  'nowcoder': '牛客',
  'ncss': '国家大学生就业平台',
  'boss': 'BOSS 直聘',
  'zhipin': 'BOSS 直聘',
};

class CatalogCategoryMeta {
  final String id;
  final String name;
  final String file;
  final int count;
  final int bytes;
  final String sha256;

  const CatalogCategoryMeta({
    required this.id,
    required this.name,
    required this.file,
    required this.count,
    this.bytes = 0,
    this.sha256 = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'file': file,
    'count': count,
    'bytes': bytes,
    'sha256': sha256,
  };

  factory CatalogCategoryMeta.fromJson(Map<String, dynamic> m) {
    final id = (m['id'] ?? '').toString().trim();
    return CatalogCategoryMeta(
      id: id,
      name: (m['name'] ?? jobTrackById[id]?.name ?? id).toString().trim(),
      file: (m['file'] ?? 'categories/$id.json').toString().trim(),
      count: (m['count'] is num) ? (m['count'] as num).toInt() : 0,
      bytes: (m['bytes'] is num) ? (m['bytes'] as num).toInt() : 0,
      sha256: (m['sha256'] ?? '').toString().trim(),
    );
  }
}

class CatalogSourceMeta {
  final String id;
  final String name;
  final String file;
  final int count;
  final String sha256;

  const CatalogSourceMeta({
    required this.id,
    required this.name,
    required this.file,
    this.count = 0,
    this.sha256 = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'file': file,
    'count': count,
    'sha256': sha256,
  };

  factory CatalogSourceMeta.fromJson(Map<String, dynamic> m) {
    final id = (m['id'] ?? '').toString().trim();
    return CatalogSourceMeta(
      id: id,
      name: (m['name'] ?? _sourceDisplayNames[id] ?? id).toString().trim(),
      file: (m['file'] ?? 'sources/$id.json').toString().trim(),
      count: (m['count'] is num) ? (m['count'] as num).toInt() : 0,
      sha256: (m['sha256'] ?? '').toString().trim(),
    );
  }
}

class CatalogJob {
  final String id;
  final String source;
  final String sourceName;
  final String company;
  final String role;
  final String city;
  final List<String> cities;
  final String kind;
  final String category;
  final String track;
  final String trackName;
  final String salary;
  final String url;
  final String duties;
  final String requirements;
  final String updatedAt;
  final bool hasDetail;

  const CatalogJob({
    required this.id,
    required this.source,
    this.sourceName = '',
    required this.company,
    required this.role,
    required this.city,
    required this.cities,
    required this.kind,
    required this.category,
    this.track = '',
    this.trackName = '',
    this.salary = '',
    required this.url,
    required this.duties,
    required this.requirements,
    required this.updatedAt,
    bool? hasDetail,
  }) : hasDetail = hasDetail ?? (duties != '' || requirements != '');

  Job toJob() => (company, role, city, kind);

  String get jobKey => '$company|$role|$city|$kind';

  String get platform {
    if (sourceName.isNotEmpty) return sourceName;
    if (source.isNotEmpty) {
      return _sourceDisplayNames[source] ?? source;
    }
    return company.isNotEmpty ? '$company官网' : '';
  }

  String get displayTrack {
    if (trackName.isNotEmpty) return trackName;
    if (track.isNotEmpty) return jobTrackById[track]?.name ?? track;
    return '';
  }

  bool get needsDetailFetch =>
      hasDetail && duties.isEmpty && requirements.isEmpty && source.isNotEmpty;

  CatalogJob copyWith({
    String? duties,
    String? requirements,
    bool? hasDetail,
    String? track,
    String? trackName,
  }) => CatalogJob(
    id: id,
    source: source,
    sourceName: sourceName,
    company: company,
    role: role,
    city: city,
    cities: cities,
    kind: kind,
    category: category,
    track: track ?? this.track,
    trackName: trackName ?? this.trackName,
    salary: salary,
    url: url,
    duties: duties ?? this.duties,
    requirements: requirements ?? this.requirements,
    updatedAt: updatedAt,
    hasDetail: hasDetail ?? this.hasDetail,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'source': source,
    'sourceName': sourceName,
    'company': company,
    'role': role,
    'city': city,
    'cities': cities,
    'kind': kind,
    'category': category,
    'track': track,
    'trackName': trackName,
    'salary': salary,
    'url': url,
    'duties': duties,
    'requirements': requirements,
    'updatedAt': updatedAt,
    'hasDetail': hasDetail,
  };

  factory CatalogJob.fromJson(Map<String, dynamic> m) {
    final rawCities = m['cities'];
    final cityList = rawCities is List
        ? rawCities.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];
    final city = (m['city'] ?? (cityList.isNotEmpty ? cityList.first : '全国'))
        .toString()
        .trim();
    final duties = (m['duties'] ?? '').toString().trim();
    final requirements = (m['requirements'] ?? '').toString().trim();
    final track = (m['track'] ?? '').toString().trim();
    final trackName = (m['trackName'] ?? '').toString().trim();
    final rawHasDetail = m['hasDetail'];
    final hasDetail = rawHasDetail is bool
        ? rawHasDetail
        : (duties.isNotEmpty || requirements.isNotEmpty);
    return CatalogJob(
      id: (m['id'] ?? '').toString(),
      source: (m['source'] ?? '').toString(),
      sourceName: (m['sourceName'] ?? '').toString().trim(),
      company: (m['company'] ?? '').toString().trim(),
      role: (m['role'] ?? '').toString().trim(),
      city: city.isEmpty ? '全国' : city,
      cities: cityList.isEmpty ? [city.isEmpty ? '全国' : city] : cityList,
      kind: (m['kind'] ?? '社招').toString().trim(),
      category: (m['category'] ?? '').toString().trim(),
      track: track,
      trackName: trackName.isNotEmpty
          ? trackName
          : (jobTrackById[track]?.name ?? ''),
      salary: (m['salary'] ?? '').toString().trim(),
      url: (m['url'] ?? '').toString().trim(),
      duties: duties,
      requirements: requirements,
      updatedAt: (m['updatedAt'] ?? '').toString().trim(),
      hasDetail: hasDetail,
    );
  }
}

class CatalogNews {
  final String company;
  final String title;
  final String summary;
  final String date;
  final String url;

  const CatalogNews({
    required this.company,
    required this.title,
    required this.summary,
    required this.date,
    required this.url,
  });

  Map<String, dynamic> toJson() => {
    'company': company,
    'title': title,
    'summary': summary,
    'date': date,
    'url': url,
  };

  factory CatalogNews.fromJson(Map<String, dynamic> m) => CatalogNews(
    company: (m['company'] ?? '').toString().trim(),
    title: (m['title'] ?? '').toString().trim(),
    summary: (m['summary'] ?? '').toString().trim(),
    date: (m['date'] ?? '').toString().trim(),
    url: (m['url'] ?? '').toString().trim(),
  );
}

class CatalogState {
  final List<CatalogJob> items;
  final List<CatalogNews> news;
  final List<CatalogCategoryMeta> categories;
  final Map<String, CatalogSourceMeta> sources;
  final Map<String, String> loadedTracks;
  final Map<String, String> loadedDetailSources;
  final Set<String> loadingDetailSources;
  final String? version;
  final DateTime? generatedAt;
  final int totalRemoteJobs;
  final bool loading;
  final String? error;

  late final List<Job> jobs = List<Job>.unmodifiable([
    for (final item in items) item.toJob(),
  ]);

  late final Map<String, CatalogJob> _byKey = {
    for (final item in items) item.jobKey: item,
  };

  late final Map<String, CatalogCategoryMeta> categoryById = {
    for (final c in categories) c.id: c,
  };

  CatalogState({
    this.items = const [],
    this.news = const [],
    this.categories = const [],
    this.sources = const {},
    this.loadedTracks = const {},
    this.loadedDetailSources = const {},
    this.loadingDetailSources = const {},
    this.version,
    this.generatedAt,
    this.totalRemoteJobs = 0,
    this.loading = false,
    this.error,
  });

  bool get supportsCategoryShards => categories.isNotEmpty;

  CatalogJob? detailFor(Job j) => _byKey['${j.$1}|${j.$2}|${j.$3}|${j.$4}'];

  Map<String, int> get categoryCounts => {
    for (final c in categories) c.id: c.count,
  };

  CatalogState copyWith({
    List<CatalogJob>? items,
    List<CatalogNews>? news,
    List<CatalogCategoryMeta>? categories,
    Map<String, CatalogSourceMeta>? sources,
    Map<String, String>? loadedTracks,
    Map<String, String>? loadedDetailSources,
    Set<String>? loadingDetailSources,
    String? version,
    DateTime? generatedAt,
    int? totalRemoteJobs,
    bool? loading,
    String? error,
    bool clearError = false,
  }) => CatalogState(
    items: items ?? this.items,
    news: news ?? this.news,
    categories: categories ?? this.categories,
    sources: sources ?? this.sources,
    loadedTracks: loadedTracks ?? this.loadedTracks,
    loadedDetailSources: loadedDetailSources ?? this.loadedDetailSources,
    loadingDetailSources: loadingDetailSources ?? this.loadingDetailSources,
    version: version ?? this.version,
    generatedAt: generatedAt ?? this.generatedAt,
    totalRemoteJobs: totalRemoteJobs ?? this.totalRemoteJobs,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
  );
}

final catalogDio = Provider<Dio>(
  (ref) => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      responseType: ResponseType.plain,
      headers: {'Accept': 'application/json'},
    ),
  ),
);

final catalogAutoFetch = Provider<bool>((ref) => true);

final catalog = NotifierProvider<CatalogNotifier, CatalogState>(
  CatalogNotifier.new,
);

class CatalogNotifier extends Notifier<CatalogState> {
  bool _bootstrapped = false;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  CatalogState build() {
    final cached = _loadCache();
    if (!_bootstrapped && ref.read(catalogAutoFetch) && !_isWidgetTest) {
      _bootstrapped = true;
      Future.microtask(() => refresh(silent: true));
    }
    return cached;
  }

  CatalogState _loadCache() {
    final prefs = ref.read(storage);
    final raw =
        prefs?.getString(_catalogCacheKey) ??
        prefs?.getString(_legacyCatalogCacheKey);
    if (raw == null || raw.isEmpty) return CatalogState();
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return CatalogState();
      final items = _parseJobs(map['jobs']);
      final newsItems = _parseNews(map['news']);
      final categories = _parseCategories(map['categories']);
      final sources = _parseSources(map['sources']);
      final loadedTracks = _parseStringMap(map['loadedTracks']);
      final loadedDetailSources = _parseStringMap(map['loadedDetailSources']);
      final totalRemoteJobs = (map['totalRemoteJobs'] is num)
          ? (map['totalRemoteJobs'] as num).toInt()
          : items.length;
      return CatalogState(
        items: items,
        news: newsItems,
        categories: categories,
        sources: sources,
        loadedTracks: loadedTracks,
        loadedDetailSources: loadedDetailSources,
        version: map['version']?.toString(),
        generatedAt: DateTime.tryParse(map['generatedAt']?.toString() ?? ''),
        totalRemoteJobs: totalRemoteJobs,
      );
    } catch (_) {
      return CatalogState();
    }
  }

  Future<void> _saveCache(CatalogState next) async {
    final prefs = ref.read(storage);
    if (prefs == null) return;
    final payload = {
      'version': next.version,
      'generatedAt': next.generatedAt?.toIso8601String(),
      'totalRemoteJobs': next.totalRemoteJobs,
      'jobs': [for (final item in next.items) item.toJson()],
      'news': [for (final n in next.news) n.toJson()],
      'categories': [for (final c in next.categories) c.toJson()],
      'sources': [for (final s in next.sources.values) s.toJson()],
      'loadedTracks': next.loadedTracks,
      'loadedDetailSources': next.loadedDetailSources,
    };
    await prefs.setString(_catalogCacheKey, jsonEncode(payload));
  }

  List<String> _mirrorBases() {
    final custom = ref.read(settings)['catalogUrl']?.toString().trim() ?? '';
    return [
      if (custom.isNotEmpty && custom.startsWith('https://'))
        custom.replaceFirst(RegExp(r'/+$'), ''),
      ...defaultCatalogMirrors,
    ];
  }

  Future<dynamic> _getJson(Dio dio, String url) async {
    final resp = await dio.get<String>(url);
    final body = resp.data;
    if (body == null || body.isEmpty) {
      throw const FormatException('Empty response body');
    }
    return jsonDecode(body);
  }

  Future<bool> refresh({
    bool force = false,
    bool silent = false,
    Set<String>? tracks,
    bool loadAllTracks = false,
  }) async {
    if (state.loading) return false;
    state = state.copyWith(loading: true, clearError: !silent);

    final dio = ref.read(catalogDio);
    Object? lastError;

    for (final base in _mirrorBases()) {
      try {
        final manifestRaw = await _getJson(dio, '$base/manifest.json');
        if (manifestRaw is! Map) {
          throw const FormatException('Invalid manifest');
        }
        final schemaVersion = manifestRaw['schemaVersion'];
        if (schemaVersion is num && schemaVersion > _supportedSchemaVersion) {
          throw FormatException('Unsupported schema version: $schemaVersion');
        }

        final version = manifestRaw['version']?.toString();
        final generatedAt = DateTime.tryParse(
          manifestRaw['generatedAt']?.toString() ?? '',
        );
        final categories = _parseCategories(manifestRaw['categories']);
        final sources = _parseSources(manifestRaw['sources']);
        final totalRemote = (manifestRaw['totalJobs'] is num)
            ? (manifestRaw['totalJobs'] as num).toInt()
            : 0;

        // Fetch news (non-fatal)
        List<CatalogNews> parsedNews = state.news;
        final newsFile = manifestRaw['newsFile']?.toString();
        if (newsFile != null && newsFile.isNotEmpty) {
          try {
            final safeNews = _safeRelativePath(newsFile);
            final newsRaw = await _getJson(dio, '$base/$safeNews');
            parsedNews = _parseNews(newsRaw);
          } catch (_) {
            // Keep cached news if news.json is unavailable.
          }
        }

        // V2 sharded path: fetch only requested/selected category index shards.
        if (categories.isNotEmpty) {
          final catMap = {for (final c in categories) c.id: c};
          final desiredTracks = loadAllTracks
              ? catMap.keys.toSet()
              : (tracks ?? selectedTracksFromSettings(ref.read(settings)));

          // Keep already loaded items from tracks that are still up-to-date.
          final mergedById = <String, CatalogJob>{};
          final nextLoadedTracks = <String, String>{};
          final nextLoadedDetails = Map<String, String>.from(
            state.loadedDetailSources,
          );

          // Invalidate cached detail sources whose sha256 changed.
          for (final sid in nextLoadedDetails.keys.toList()) {
            final remoteSha = sources[sid]?.sha256 ?? '';
            if (remoteSha.isNotEmpty && remoteSha != nextLoadedDetails[sid]) {
              nextLoadedDetails.remove(sid);
            }
          }

          // Preserve previously cached details by job id if source is still valid.
          final existingById = {for (final j in state.items) j.id: j};

          for (final item in state.items) {
            final tid = item.track;
            if (tid.isEmpty) continue;
            final remoteMeta = catMap[tid];
            final localSha = state.loadedTracks[tid];
            if (!force &&
                remoteMeta != null &&
                localSha != null &&
                remoteMeta.sha256.isNotEmpty &&
                localSha == remoteMeta.sha256) {
              mergedById[item.id] = item;
              nextLoadedTracks[tid] = localSha;
            }
          }

          // Fetch missing or updated desired tracks.
          for (final tid in desiredTracks) {
            final meta = catMap[tid];
            if (meta == null) continue;
            if (!force &&
                nextLoadedTracks.containsKey(tid) &&
                nextLoadedTracks[tid] == meta.sha256 &&
                meta.sha256.isNotEmpty) {
              continue;
            }
            if (meta.count == 0) {
              nextLoadedTracks[tid] = meta.sha256;
              continue;
            }
            final safeFile = _safeRelativePath(meta.file);
            final raw = await _getJson(dio, '$base/$safeFile');
            final parsed = _parseJobs(raw);
            for (final job in parsed) {
              final prev = existingById[job.id];
              final keepDetail =
                  prev != null &&
                  (prev.duties.isNotEmpty || prev.requirements.isNotEmpty) &&
                  nextLoadedDetails.containsKey(job.source);
              mergedById[job.id] = keepDetail
                  ? job.copyWith(
                      duties: prev.duties,
                      requirements: prev.requirements,
                      hasDetail: true,
                    )
                  : job;
            }
            nextLoadedTracks[tid] = meta.sha256;
          }

          final mergedList = mergedById.values.toList()
            ..sort((a, b) {
              final cmp = b.updatedAt.compareTo(a.updatedAt);
              return cmp != 0 ? cmp : b.id.compareTo(a.id);
            });

          final next = CatalogState(
            items: mergedList,
            news: parsedNews,
            categories: categories,
            sources: sources,
            loadedTracks: nextLoadedTracks,
            loadedDetailSources: nextLoadedDetails,
            version: version,
            generatedAt: generatedAt ?? DateTime.now(),
            totalRemoteJobs: totalRemote > 0 ? totalRemote : mergedList.length,
            loading: false,
          );
          state = next;
          await _saveCache(next);
          return true;
        }

        // Legacy V1 fallback: fetch full jobs.json
        if (!force &&
            version != null &&
            version == state.version &&
            state.items.isNotEmpty) {
          state = state.copyWith(
            loading: false,
            generatedAt: generatedAt ?? state.generatedAt,
            clearError: true,
          );
          return true;
        }

        final jobsFile = _safeRelativePath(
          manifestRaw['jobsFile']?.toString() ?? 'jobs.json',
        );
        final jobsRaw = await _getJson(dio, '$base/$jobsFile');
        final parsedJobs = _parseJobs(jobsRaw);

        final next = CatalogState(
          items: parsedJobs,
          news: parsedNews,
          categories: const [],
          sources: sources,
          loadedTracks: const {},
          loadedDetailSources: const {},
          version: version,
          generatedAt: generatedAt ?? DateTime.now(),
          totalRemoteJobs: parsedJobs.length,
          loading: false,
        );
        state = next;
        await _saveCache(next);
        return true;
      } catch (e) {
        lastError = e;
      }
    }

    state = state.copyWith(
      loading: false,
      error: silent ? null : '同步失败，请稍后重试',
    );
    assert(() {
      // ignore: avoid_print
      if (lastError != null && !silent) print('Catalog sync failed: $lastError');
      return true;
    }());
    return false;
  }

  /// Ensure the specified category tracks are downloaded and cached.
  Future<bool> ensureTracks(Set<String> tracks, {bool force = false}) async {
    if (tracks.isEmpty) return true;
    if (!state.supportsCategoryShards) {
      return refresh(force: force, tracks: tracks);
    }
    final needFetch = tracks.any((t) {
      final meta = state.categoryById[t];
      if (meta == null) return false;
      if (force) return true;
      return !state.loadedTracks.containsKey(t) ||
          (meta.sha256.isNotEmpty && state.loadedTracks[t] != meta.sha256);
    });
    if (!needFetch) return true;
    return refresh(force: force, tracks: tracks);
  }

  /// Load all category index shards on demand (e.g. when user picks "全部方向").
  Future<bool> loadAllTracks({bool force = false}) =>
      refresh(force: force, loadAllTracks: true);

  /// Lazy-load full JD (duties & requirements) for a job by fetching its source shard.
  Future<bool> ensureDetail(CatalogJob job) async {
    if (!job.needsDetailFetch) return true;
    final sourceId = job.source;
    if (sourceId.isEmpty) return false;
    if (state.loadingDetailSources.contains(sourceId)) return false;

    final sourceMeta = state.sources[sourceId];
    final remoteSha = sourceMeta?.sha256 ?? '';
    if (state.loadedDetailSources.containsKey(sourceId) &&
        (remoteSha.isEmpty || state.loadedDetailSources[sourceId] == remoteSha)) {
      return true;
    }

    state = state.copyWith(
      loadingDetailSources: {...state.loadingDetailSources, sourceId},
    );

    final dio = ref.read(catalogDio);
    final shardFile = _safeRelativePath(
      sourceMeta?.file ?? 'sources/$sourceId.json',
    );

    for (final base in _mirrorBases()) {
      try {
        final raw = await _getJson(dio, '$base/$shardFile');
        final fullJobs = _parseJobs(raw);
        final detailById = {for (final f in fullJobs) f.id: f};

        final updatedItems = [
          for (final item in state.items)
            if (detailById.containsKey(item.id))
              item.copyWith(
                duties: detailById[item.id]!.duties,
                requirements: detailById[item.id]!.requirements,
                hasDetail:
                    detailById[item.id]!.duties.isNotEmpty ||
                    detailById[item.id]!.requirements.isNotEmpty,
              )
            else
              item,
        ];

        final nextLoading = Set<String>.from(state.loadingDetailSources)
          ..remove(sourceId);
        final nextLoadedDetails = {
          ...state.loadedDetailSources,
          sourceId: remoteSha.isNotEmpty ? remoteSha : 'loaded',
        };
        final next = state.copyWith(
          items: updatedItems,
          loadedDetailSources: nextLoadedDetails,
          loadingDetailSources: nextLoading,
        );
        state = next;
        await _saveCache(next);
        return true;
      } catch (_) {
        // Try next mirror
      }
    }

    final nextLoading = Set<String>.from(state.loadingDetailSources)
      ..remove(sourceId);
    state = state.copyWith(loadingDetailSources: nextLoading);
    return false;
  }

  static String _safeRelativePath(String path) {
    final cleaned = path.replaceAll('\\', '/').replaceFirst(RegExp(r'^/+'), '');
    if (cleaned.isEmpty || cleaned.contains('..') || cleaned.contains('://')) {
      throw FormatException('Unsafe catalog path: $path');
    }
    return cleaned;
  }

  static bool _isRecent(String updatedAt, [DateTime? now]) {
    if (updatedAt.isEmpty) return false;
    final parsed = DateTime.tryParse(updatedAt);
    if (parsed == null) return false;
    final current = (now ?? DateTime.now()).toUtc();
    final cutoff = DateTime.utc(
      current.year,
      current.month,
      current.day,
    ).subtract(const Duration(days: _maxJobAgeDays));
    return !parsed.toUtc().isBefore(cutoff);
  }

  static List<CatalogJob> _parseJobs(dynamic raw) {
    if (raw is! List) return const [];
    final result = <CatalogJob>[];
    for (final entry in raw) {
      if (entry is Map) {
        final item = CatalogJob.fromJson(Map<String, dynamic>.from(entry));
        if (item.company.isNotEmpty &&
            item.role.isNotEmpty &&
            _isRecent(item.updatedAt)) {
          result.add(item);
        }
      }
    }
    return result;
  }

  static List<CatalogNews> _parseNews(dynamic raw) {
    if (raw is! List) return const [];
    final result = <CatalogNews>[];
    for (final entry in raw) {
      if (entry is Map) {
        final item = CatalogNews.fromJson(Map<String, dynamic>.from(entry));
        if (item.title.isNotEmpty) {
          result.add(item);
        }
      }
    }
    return result;
  }

  static List<CatalogCategoryMeta> _parseCategories(dynamic raw) {
    if (raw is! List) return const [];
    final result = <CatalogCategoryMeta>[];
    for (final entry in raw) {
      if (entry is Map) {
        final item = CatalogCategoryMeta.fromJson(
          Map<String, dynamic>.from(entry),
        );
        if (item.id.isNotEmpty) result.add(item);
      }
    }
    return result;
  }

  static Map<String, CatalogSourceMeta> _parseSources(dynamic raw) {
    if (raw is! List) return const {};
    final result = <String, CatalogSourceMeta>{};
    for (final entry in raw) {
      if (entry is Map) {
        final item = CatalogSourceMeta.fromJson(
          Map<String, dynamic>.from(entry),
        );
        if (item.id.isNotEmpty) result[item.id] = item;
      }
    }
    return result;
  }

  static Map<String, String> _parseStringMap(dynamic raw) {
    if (raw is! Map) return const {};
    return {
      for (final e in raw.entries)
        if (e.key != null && e.value != null)
          e.key.toString(): e.value.toString(),
    };
  }
}
