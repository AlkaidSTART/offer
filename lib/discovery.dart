import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';

const sources = {
  '字节跳动': 'https://jobs.bytedance.com/',
  '微信': 'https://careers.tencent.com/',
  '腾讯': 'https://join.qq.com/',
  '小米': 'https://hr.xiaomi.com/',
  '网易': 'https://hr.163.com/',
};
Future<void> openSite(BuildContext c, String link) async {
  final uri = Uri.tryParse(link);
  try {
    if (uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        await launchUrl(uri)) {
      return;
    }
  } catch (_) {}
  if (c.mounted) notice(c, '无法打开链接');
}

const prefsFields = {
  '求职类型': Icons.work_outline,
  '目标城市': Icons.location_on_outlined,
  '岗位方向': Icons.layers_outlined,
  '技术关键词': Icons.code,
  '学历': Icons.school_outlined,
  '毕业年份': Icons.calendar_month,
  '关注公司': Icons.business,
  '屏蔽公司': Icons.block,
  '排除关键词': Icons.remove_circle_outline,
  '薪资范围': Icons.payments_outlined,
};

class PreferencesPage extends ConsumerStatefulWidget {
  const PreferencesPage({super.key});
  @override
  ConsumerState<PreferencesPage> createState() => _PrefsState();
}

class _PrefsState extends ConsumerState<PreferencesPage> {
  late final values = Map<String, dynamic>.from(
    ref.read(settings)['prefs'] ??
        {'技术关键词': ref.read(storage)?.getString('ui.keywords') ?? ''},
  );
  @override
  Widget build(BuildContext context) => PageBody('求职偏好', [
    group([
      for (final f in prefsFields.entries)
        setting(
          f.value,
          f.key,
          (values[f.key] ?? '') == '' ? '未设置' : values[f.key],
          () async {
            final v = await input(
              context,
              f.key,
              values[f.key] ?? '',
              '选填，多个值用逗号分隔',
            );
            if (mounted && v != null) setState(() => values[f.key] = v);
          },
        ),
      SwitchListTile.adaptive(
        title: const Text('保留薪资未知岗位'),
        value: values['unknown'] ?? true,
        onChanged: (v) {
          Haptics.tap();
          setState(() => values['unknown'] = v);
        },
      ),
    ]),
    primary('保存', () async {
      await ref.read(settings.notifier).put('prefs', values);
      Haptics.success();
      if (context.mounted) Navigator.pop(context, true);
    }),
  ]);
}

bool matchesJob(Job j, Map prefs) {
  bool has(String key, String text, {bool empty = true}) {
    final words = (prefs[key] ?? '')
        .toString()
        .trim()
        .toLowerCase()
        .split(RegExp(r'[，、, ]+'))
        .where((s) => s.isNotEmpty);
    return words.isEmpty ? empty : words.any(text.toLowerCase().contains);
  }

  final description = j.$2 + (j.$2.contains('设计') ? ' 设计' : ' 客户端 技术 移动端');
  return has('目标城市', j.$3) &&
      has('求职类型', j.$4) &&
      has('岗位方向', description) &&
      has('技术关键词', description) &&
      !has('屏蔽公司', j.$1, empty: false) &&
      !has('排除关键词', j.$1 + j.$2, empty: false) &&
      prefs['unknown'] != false;
}

const briefs = {
  '字节跳动': (
    '负责 Android 客户端应用的开发与优化，参与核心功能的设计、实现与迭代。',
    '熟悉 Kotlin 和 Java，具备扎实的 Android 开发基础。',
  ),
  '微信': ('负责微信 iOS 客户端核心功能开发，参与产品迭代与性能优化。', '熟悉 Swift 与 UIKit，具备 iOS 开发经验。'),
  '小米': ('参与 Flutter 跨平台应用开发，优化交互与渲染性能。', '熟悉 Dart 和 Flutter 组件体系。'),
  '网易': ('参与多端客户端的功能开发与维护。', '掌握基础数据结构和客户端调试工具。'),
  '云栖设计': ('参与移动产品设计和可用性测试。', '熟悉交互原型与视觉设计工具。'),
};

class JobPage extends StatelessWidget {
  final Job j;
  final Widget? bookmark;
  const JobPage(this.j, {super.key, this.bookmark});
  @override
  Widget build(BuildContext context) {
    final info = briefs[j.$1]!, url = sources[j.$1];
    return PageBody('岗位详情', [
      group([
        ListTile(
          leading: Logo(j.$1),
          title: Text(
            j.$1,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          trailing: bookmark,
        ),
        ListTile(
          title: Text(
            j.$2,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 21),
          ),
          subtitle: Text('${j.$3} · ${j.$4} · 本科及以上'),
        ),
      ]),
      for (final pair in [('岗位职责', info.$1), ('任职要求', info.$2)]) ...[
        gap,
        group([
          ListTile(
            leading: const Icon(
              Icons.circle,
              color: Color(0xff83b55f),
              size: 12,
            ),
            title: Text(
              pair.$1,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              pair.$2,
              style: const TextStyle(height: 1.55, fontSize: 16),
            ),
          ),
        ]),
      ],
      gap,
      group([
        ListTile(
          title: const Text('示例岗位'),
          subtitle: const Text('仅供预览，具体职位以官网为准'),
          trailing: url == null
              ? null
              : pill('招聘官网 ↗', () => openSite(context, url), selected: true),
        ),
      ]),
      gap,
      Row(
        children: [
          Expanded(
            child: PressScale(
              scale: 0.96,
              haptic: true,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, '待投递'),
                child: const Text('加入待投递'),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: PressScale(
              scale: 0.96,
              haptic: true,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, '已投递'),
                child: const Text('记录已投递'),
              ),
            ),
          ),
        ],
      ),
    ]);
  }
}

class SnapshotPage extends StatelessWidget {
  final Application a;
  const SnapshotPage(this.a, {super.key});
  @override
  Widget build(BuildContext context) {
    final data = a.info;
    final url = data['link'] ?? '';
    return PageBody('岗位快照', [
      identity(a.company, a.role, a.city),
      section('投递时的岗位信息'),
      group([
        for (final (key, label, icon) in [
          ('date', '记录日期', Icons.today),
          ('type', '招聘类型', Icons.work_outline),
          ('channel', '投递渠道', Icons.send_outlined),
          ('duties', '岗位职责', Icons.description_outlined),
          ('requirements', '任职要求', Icons.person_outline),
          ('salary', '薪资', Icons.payments_outlined),
          ('resume', '简历版本', Icons.article_outlined),
        ])
          ListTile(
            leading: Icon(icon),
            title: Text(label),
            subtitle: Text(
              (data[key] ?? '').isNotEmpty
                  ? data[key]!
                  : key == 'date'
                  ? a.events.last['time']!
                  : '未记录',
            ),
          ),
        setting(
          Icons.link,
          '原始链接',
          url.isEmpty ? '未记录' : '查看链接',
          url.isEmpty ? null : () => openSite(context, url),
        ),
      ]),
    ]);
  }
}

const news = [
  ('腾讯', '腾讯 2027 届校园招聘启动', '面向应届毕业生，覆盖技术、产品、设计等方向。', '03-01'),
  ('小米', '小米暑期实习开放申请', '开放研发、算法、产品和市场实习岗位。', '02-26'),
  ('字节跳动', '字节跳动春招补录开启', '春季校园招聘补录，涵盖研发和产品方向。', '02-20'),
];

class NewsPage extends StatefulWidget {
  const NewsPage({super.key});
  @override
  State<NewsPage> createState() => _NewsState();
}

class _NewsState extends State<NewsPage> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final filtered = news.where((e) => e.$2.contains(q));
    return PageBody('招聘公告', [
      findBox('搜索招聘公告', (v) => setState(() => q = v.trim())),
      section('最新发布'),
      group([
        if (filtered.isEmpty) const ListTile(title: Text('暂无匹配公告')),
        for (final n in filtered)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: ListTile(
              leading: Logo(n.$1),
              title: Text(
                n.$2,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.$3),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('2027-${n.$4}'),
                      pill(
                        '招聘官网 ↗',
                        () => openSite(context, sources[n.$1]!),
                        selected: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ]),
    ], subtitle: '示例数据 · 招聘信息请以官网为准');
  }
}

class Favorites extends StatefulWidget {
  final Set<Job> saved;
  final void Function(Job) toggle;
  const Favorites(this.saved, this.toggle, {super.key});
  @override
  State<Favorites> createState() => _FavoritesState();
}

class _FavoritesState extends State<Favorites> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final list = widget.saved.where(
      (j) => (j.$1 + j.$2).toLowerCase().contains(q),
    );
    return PageBody('我的收藏', [
      findBox('搜索公司或岗位', (v) => setState(() => q = v.trim().toLowerCase())),
      if (list.isEmpty) ...[
        heroArt(Icons.bookmark_outline),
        const Center(child: Text('暂无匹配的收藏')),
      ],
      for (final expired in [false, true])
        if (list.any((j) => !jobs.contains(j) == expired)) ...[
          section(expired ? '已截止' : '可投递'),
          group([
            for (final j in list.where((j) => !jobs.contains(j) == expired))
              ListTile(
                leading: Logo(j.$1),
                title: Text(j.$2),
                subtitle: Text('${j.$1} · ${j.$3} · ${j.$4}'),
                trailing: IconButton(
                  tooltip: '取消收藏',
                  icon: const Icon(Icons.bookmark, color: green),
                  onPressed: () {
                    Haptics.tap();
                    setState(() => widget.toggle(j));
                  },
                ),
                onTap: expired
                    ? null
                    : () async {
                        final action = await pushPage<String>(
                          context,
                          JobPage(j),
                        );
                        if (context.mounted && action != null) {
                          Navigator.pop(context, (j, action));
                        }
                      },
              ),
          ]),
        ],
      gap,
      const Center(child: Text('收藏不会自动加入待投递。')),
    ]);
  }
}
