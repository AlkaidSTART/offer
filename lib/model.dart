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
  String get stage => events.first['stage']!;
  String get status => events.first['status']!;
  String get time => events.first['time']!;
  Application update(Map<String, String> event) =>
      Application(company, role, city, batch, [event, ...events], info: info);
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
              {'name': name, 'group': '面试中', 'category': '面试中', 'color': 7},
          ])
    Map<String, dynamic>.from(s),
];
