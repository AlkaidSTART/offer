import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const stages = ['待投递', '已投递', '笔试', '面试中', 'Offer', '已结束'];
const batches = ['2027 春招', '日常实习', '2026 秋招'];
const jobs = <Job>[];
typedef Job = (String, String, String, String);

class Application {
  final bool archived;
  final DateTime? deleted;
  final Map<String, String> info;
  bool get visible => deleted == null;
  int get remaining =>
      deleted == null ? 30 : 30 - DateTime.now().difference(deleted!).inDays;
  final String company, role, city, batch;
  final List<Map<String, String>> events;
  const Application(
    this.company,
    this.role,
    this.city,
    this.batch,
    this.events, {
    this.archived = false,
    this.deleted,
    this.info = const {},
  });
  Application toggleArchive() => Application(
    company,
    role,
    city,
    batch,
    events,
    archived: !archived,
    info: info,
  );
  Application recycle() => Application(
    company,
    role,
    city,
    batch,
    events,
    info: info,
    archived: archived,
    deleted: deleted == null ? DateTime.now() : null,
  );
  Application editBasics({
    required String company,
    required String role,
    required String city,
    required String batch,
    required Map<String, String> info,
  }) => Application(
    company,
    role,
    city,
    batch,
    events,
    archived: archived,
    deleted: deleted,
    info: info,
  );
  Application removeEventAt(int index) {
    if (events.length <= 1 || index < 0 || index >= events.length) return this;
    final next = List<Map<String, String>>.of(events)..removeAt(index);
    return Application(
      company,
      role,
      city,
      batch,
      next,
      archived: archived,
      deleted: deleted,
      info: info,
    );
  }

  String get stage => events.first['stage']!;
  String get status => events.first['status']!;
  String get time => events.first['time']!;
  String get jobType {
    final t = info['type'] ?? '';
    return t == '未设置' ? '' : t;
  }

  DateTime? get scheduledAt {
    final raw = events.first['scheduled'];
    return raw == null ? null : DateTime.tryParse(raw);
  }

  DateTime? get recordedAt {
    final raw = events.first['recorded'];
    if (raw != null) {
      final dt = DateTime.tryParse(raw);
      if (dt != null) return dt;
    }
    final date = info['date'];
    return date == null ? null : DateTime.tryParse(date);
  }

  bool get isUpcomingInterview {
    final dt = scheduledAt;
    if (dt == null || stage == '已结束' || stage == 'Offer') return false;
    return dt.isAfter(DateTime.now().subtract(const Duration(hours: 2)));
  }

  int? get waitingDays {
    if (stage != '已投递' && !status.contains('待反馈')) return null;
    final dt = recordedAt;
    if (dt == null) return null;
    final diff = DateTime.now().difference(dt).inDays;
    return diff >= 0 ? diff : null;
  }

  Application update(Map<String, String> event) => Application(
    company,
    role,
    city,
    batch,
    [event, ...events],
    archived: archived,
    deleted: deleted,
    info: info,
  );
  Map<String, dynamic> toJson() => {
    'company': company,
    'role': role,
    'city': city,
    'batch': batch,
    'events': events,
    'archived': archived,
    'info': info,
    'deleted': deleted?.toIso8601String(),
  };
  factory Application.fromJson(Map<String, dynamic> m) => Application(
    m['company'],
    m['role'],
    m['city'],
    m['batch'],
    [for (final e in m['events']) Map<String, String>.from(e)],
    archived: m['archived'] ?? false,
    info: Map<String, String>.from(m['info'] ?? {}),
    deleted: DateTime.tryParse(m['deleted'] ?? ''),
  );
}

Map<String, String> event(
  String stage,
  String status,
  String time, [
  String note = '',
]) => {'stage': stage, 'status': status, 'time': time, 'note': note};

String formatRelativeTime(DateTime target) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(target.year, target.month, target.day);
  final diffDays = day.difference(today).inDays;
  final hm =
      '${target.hour.toString().padLeft(2, '0')}:${target.minute.toString().padLeft(2, '0')}';
  if (diffDays == 0) return '今天 $hm';
  if (diffDays == 1) return '明天 $hm';
  if (diffDays == 2) return '后天 $hm';
  if (diffDays == -1) return '昨天 $hm';
  if (diffDays > 2 && diffDays <= 6) {
    const weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    return '${weekdays[target.weekday - 1]} $hm';
  }
  return '${target.month}月${target.day}日 $hm';
}

final storage = Provider<SharedPreferences?>((ref) => null);
final board = NotifierProvider<Board, List<Application>>(Board.new);

class Board extends Notifier<List<Application>> {
  @override
  List<Application> build() {
    final data = ref.watch(storage)?.getString('ui.preview.v1');
    return data == null
        ? const []
        : [for (final item in jsonDecode(data)) Application.fromJson(item)];
  }

  Future<void> save(Application item, [Application? previous]) async {
    final next = [item, ...state.where((a) => a != previous)];
    await replace(next);
  }

  Future<void> replace(List<Application> next) async {
    next = next.where((a) => a.remaining > 0).toList();
    final prefs = ref.read(storage);
    if (prefs != null &&
        !await prefs.setString('ui.preview.v1', jsonEncode(next))) {
      throw StateError('无法保存');
    }
    state = next;
  }
}

final settings = NotifierProvider<Settings, Map<String, dynamic>>(Settings.new);

class Settings extends Notifier<Map<String, dynamic>> {
  @override
  Map<String, dynamic> build() =>
      jsonDecode(ref.watch(storage)?.getString('ui.options') ?? '{}');
  Future<void> put(String key, dynamic value) async {
    state = {...state, key: value};
    await ref.read(storage)?.setString('ui.options', jsonEncode(state));
  }

  Future<void> replaceAll(Map<String, dynamic> next) async {
    state = Map<String, dynamic>.from(next);
    await ref.read(storage)?.setString('ui.options', jsonEncode(state));
  }
}

List<String> groupNames(Map<String, dynamic> opts) =>
    List<String>.from(opts['groups'] ?? stages);
List<String> batchNames(Map<String, dynamic> opts) =>
    List<String>.from(opts['batches'] ?? batches);
List<Map<String, dynamic>> statuses(Map<String, dynamic> opts) => [
  for (final s
      in opts['statuses'] ??
          [
            for (final name in ['一面', '二面', 'HR 面'])
              {'name': name, 'group': '面试中', 'category': '面试中', 'color': 4},
          ])
    Map<String, dynamic>.from(s),
];

/// User-defined custom countdown / interview reminder model.
class CustomCountdown {
  final String id;
  final String title;
  final String subtitle;
  final DateTime targetAt;
  final int colorValue;

  const CustomCountdown({
    required this.id,
    required this.title,
    required this.targetAt,
    this.subtitle = '',
    this.colorValue = 0xffb9a9d6,
  });

  bool get isActive =>
      targetAt.isAfter(DateTime.now().subtract(const Duration(hours: 2)));

  CustomCountdown copyWith({
    String? title,
    String? subtitle,
    DateTime? targetAt,
    int? colorValue,
  }) => CustomCountdown(
    id: id,
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    targetAt: targetAt ?? this.targetAt,
    colorValue: colorValue ?? this.colorValue,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'targetAt': targetAt.toIso8601String(),
    'colorValue': colorValue,
  };

  factory CustomCountdown.fromJson(Map<String, dynamic> m) => CustomCountdown(
    id: (m['id'] ?? '').toString(),
    title: (m['title'] ?? '').toString(),
    subtitle: (m['subtitle'] ?? '').toString(),
    targetAt: DateTime.tryParse((m['targetAt'] ?? '').toString()) ??
        DateTime.now().add(const Duration(hours: 2)),
    colorValue: (m['colorValue'] is num)
        ? (m['colorValue'] as num).toInt()
        : 0xffb9a9d6,
  );
}

/// Unified countdown item combining scheduled application interviews and
/// user-created custom countdowns.
class CountdownItem {
  final String title;
  final String subtitle;
  final DateTime targetAt;
  final int colorValue;
  final Application? application;
  final CustomCountdown? custom;

  const CountdownItem({
    required this.title,
    required this.subtitle,
    required this.targetAt,
    required this.colorValue,
    this.application,
    this.custom,
  });

  bool get isCustom => custom != null;
}

/// Public Riverpod state & CRUD API for custom countdown reminders.
final countdowns = NotifierProvider<Countdowns, List<CustomCountdown>>(
  Countdowns.new,
);

class Countdowns extends Notifier<List<CustomCountdown>> {
  static const storageKey = 'ui.countdowns.v1';

  @override
  List<CustomCountdown> build() {
    final raw = ref.watch(storage)?.getString(storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map)
            CustomCountdown.fromJson(Map<String, dynamic>.from(item)),
      ]..sort((a, b) => a.targetAt.compareTo(b.targetAt));
    } catch (_) {
      return const [];
    }
  }

  Future<void> _persist(List<CustomCountdown> next) async {
    final sorted = [...next]..sort((a, b) => a.targetAt.compareTo(b.targetAt));
    await ref.read(storage)?.setString(storageKey, jsonEncode(sorted));
    state = sorted;
  }

  Future<void> add(CustomCountdown item) async {
    await _persist([...state, item]);
  }

  Future<void> update(CustomCountdown item) async {
    await _persist([
      for (final existing in state) existing.id == item.id ? item : existing,
    ]);
  }

  Future<void> remove(String id) async {
    await _persist(state.where((c) => c.id != id).toList());
  }
}

/// Collect and sort all upcoming interviews (from applications) + active custom countdowns.
List<CountdownItem> collectUpcomingCountdowns(
  List<Application> applications,
  List<CustomCountdown> customList,
) {
  final items = <CountdownItem>[
    for (final a in applications)
      if (a.isUpcomingInterview && a.scheduledAt != null)
        CountdownItem(
          title: a.status,
          subtitle: [a.company, a.role].where((s) => s.isNotEmpty).join(' · '),
          targetAt: a.scheduledAt!,
          colorValue: a.stage == '笔试' ? 0xffebd295 : 0xffb9a9d6,
          application: a,
        ),
    for (final c in customList)
      if (c.isActive)
        CountdownItem(
          title: c.title,
          subtitle: c.subtitle,
          targetAt: c.targetAt,
          colorValue: c.colorValue,
          custom: c,
        ),
  ];
  items.sort((a, b) => a.targetAt.compareTo(b.targetAt));
  return items;
}

/// Concise human-readable countdown label for banners and pills.
String formatCountdownCompact(DateTime target, [DateTime? now]) {
  final current = now ?? DateTime.now();
  final diff = target.difference(current);
  if (diff.isNegative) {
    return diff.abs().inHours < 2 ? '正在进行' : '已到期';
  }
  final days = diff.inDays;
  final hours = diff.inHours % 24;
  final minutes = diff.inMinutes % 60;
  final seconds = diff.inSeconds % 60;
  if (days > 0) return '$days天 $hours小时';
  if (hours > 0) return '$hours小时 ${minutes.toString().padLeft(2, '0')}分';
  if (minutes > 0) return '$minutes分 ${seconds.toString().padLeft(2, '0')}秒';
  return '$seconds秒后';
}
