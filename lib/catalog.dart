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

const _catalogCacheKey = 'catalog.cache.v1';
const _supportedSchemaVersion = 1;
const _maxJobAgeDays = 30;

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
  final String salary;
  final String url;
  final String duties;
  final String requirements;
  final String updatedAt;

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
    this.salary = '',
    required this.url,
    required this.duties,
    required this.requirements,
    required this.updatedAt,
  });

  Job toJob() => (company, role, city, kind);

  String get jobKey => '$company|$role|$city|$kind';

  String get platform {
    if (sourceName.isNotEmpty) return sourceName;
    if (source.isNotEmpty) {
      return _sourceDisplayNames[source] ?? source;
    }
    return company.isNotEmpty ? '$company官网' : '';
  }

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
    'salary': salary,
    'url': url,
    'duties': duties,
    'requirements': requirements,
    'updatedAt': updatedAt,
  };

  factory CatalogJob.fromJson(Map<String, dynamic> m) {
    final rawCities = m['cities'];
    final cityList = rawCities is List
        ? rawCities.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];
    final city = (m['city'] ?? (cityList.isNotEmpty ? cityList.first : '全国'))
        .toString()
        .trim();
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
      salary: (m['salary'] ?? '').toString().trim(),
      url: (m['url'] ?? '').toString().trim(),
      duties: (m['duties'] ?? '').toString().trim(),
      requirements: (m['requirements'] ?? '').toString().trim(),
      updatedAt: (m['updatedAt'] ?? '').toString().trim(),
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
  final String? version;
  final DateTime? generatedAt;
  final bool loading;
  final String? error;

  late final List<Job> jobs = List<Job>.unmodifiable([
    for (final item in items) item.toJob(),
  ]);

  late final Map<String, CatalogJob> _byKey = {
    for (final item in items) item.jobKey: item,
  };

  CatalogState({
    this.items = const [],
    this.news = const [],
    this.version,
    this.generatedAt,
    this.loading = false,
    this.error,
  });

  CatalogJob? detailFor(Job j) => _byKey['${j.$1}|${j.$2}|${j.$3}|${j.$4}'];

  CatalogState copyWith({
    List<CatalogJob>? items,
    List<CatalogNews>? news,
    String? version,
    DateTime? generatedAt,
    bool? loading,
    String? error,
    bool clearError = false,
  }) => CatalogState(
    items: items ?? this.items,
    news: news ?? this.news,
    version: version ?? this.version,
    generatedAt: generatedAt ?? this.generatedAt,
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
    final raw = ref.read(storage)?.getString(_catalogCacheKey);
    if (raw == null || raw.isEmpty) return CatalogState();
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return CatalogState();
      final items = _parseJobs(map['jobs']);
      final newsItems = _parseNews(map['news']);
      return CatalogState(
        items: items,
        news: newsItems,
        version: map['version']?.toString(),
        generatedAt: DateTime.tryParse(map['generatedAt']?.toString() ?? ''),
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
      'jobs': [for (final item in next.items) item.toJson()],
      'news': [for (final n in next.news) n.toJson()],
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

  Future<bool> refresh({bool force = false, bool silent = false}) async {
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

        final next = CatalogState(
          items: parsedJobs,
          news: parsedNews,
          version: version,
          generatedAt: generatedAt ?? DateTime.now(),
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
}
