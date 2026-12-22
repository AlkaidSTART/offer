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
  final String company, role, city, batch;
  final List<Map<String, String>> events;
  const Application(
    this.company,
    this.role,
    this.city,
    this.batch,
    this.events, {
    this.archived = false,
  });
  Application toggleArchive() =>
      Application(company, role, city, batch, events, archived: !archived);
  String get stage => events.first['stage']!;
  String get status => events.first['status']!;
  String get time => events.first['time']!;
  Application update(Map<String, String> event) =>
      Application(company, role, city, batch, [event, ...events]);
  Map<String, dynamic> toJson() => {
    'company': company,
    'role': role,
    'city': city,
    'batch': batch,
    'events': events,
    'archived': archived,
  };
  factory Application.fromJson(Map<String, dynamic> m) => Application(
    m['company'],
    m['role'],
    m['city'],
    m['batch'],
    [for (final e in m['events']) Map<String, String>.from(e)],
    archived: m['archived'] ?? false,
  );
}

Map<String, String> event(
  String stage,
  String status,
  String time, [
  String note = '',
]) => {'stage': stage, 'status': status, 'time': time, 'note': note};
List<Application> samples() => [
  Application('微信', 'iOS 开发', '广州', batches.first, [
    event('面试中', '二面', '明天 14:00'),
    event('面试中', '一面通过', '3 月 10 日'),
    event('已投递', '已提交', '3 月 5 日'),
  ]),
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
    final prefs = ref.read(storage);
    if (prefs != null &&
        !await prefs.setString('ui.preview.v1', jsonEncode(next))) {
      throw StateError('无法保存');
    }
    state = next;
  }
}
