import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const stages = ['待投递', '已投递', '笔试', '面试中', 'Offer', '已结束'];
const batches = ['2027 春招', '日常实习', '2026 秋招'];
const jobs = [
  ('字节跳动', 'Android 开发工程师', '北京', '校招'),
  ('小米', 'Flutter 开发实习生', '上海', '实习'),
  ('微信', 'iOS 开发工程师', '广州', '社招'),
  ('网易', '客户端开发工程师', '杭州', '校招'),
  ('云栖设计', '产品设计', '上海', '实习'),
];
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
List<Application> samples() => [
  Application(
    '微信',
    'iOS 开发',
    '广州',
    batches.first,
    [
      {
        ...event('面试中', '二面', '明天 14:00'),
        'scheduled': DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day + 1,
          14,
        ).toIso8601String(),
      },
      event('面试中', '一面通过', '3 月 10 日'),
      event('已投递', '已提交', '3 月 5 日'),
    ],
    info: const {
      'date': '3 月 5 日',
      'type': '校招',
      'channel': '官网',
      'duties': '负责微信 iOS 客户端核心功能开发，参与产品迭代与性能优化。',
      'requirements': '熟悉 Swift 与 UIKit，具备 iOS 开发经验。',
      'resume': 'iOS v2',
      'link': 'https://careers.tencent.com/',
      'salary': '未公开',
    },
  ),
  Application('字节跳动', '客户端开发', '北京', batches.first, [
    event('面试中', '一面待反馈', '等待 2 天'),
  ]),
  Application('云栖设计', '产品设计', '上海', batches.first, [
    event('面试中', '初面', '周五 10:30'),
  ]),
  Application('小米', 'iOS 开发', '北京', batches.first, [
    event('已投递', '已投递', '昨天 11:24'),
  ]),
  Application('网易', '客户端开发', '杭州', batches.first, [
    event('已投递', '已投递', '前天 20:17'),
  ]),
];
final storage = Provider<SharedPreferences?>((ref) => null);
final board = NotifierProvider<Board, List<Application>>(Board.new);

class Board extends Notifier<List<Application>> {
  @override
  List<Application> build() {
    final data = ref.watch(storage)?.getString('ui.preview.v1');
    return data == null
        ? samples()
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
