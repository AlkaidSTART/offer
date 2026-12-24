import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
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
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return PageBody(
      '求职偏好',
      [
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
            secondary: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: p.track,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(Icons.money_off_csred_outlined, color: p.textPrimary, size: 17.5),
            ),
            title: Text(
              '保留薪资未知岗位',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: p.textPrimary,
              ),
            ),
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
      ],
      subtitle: '仅在本机用于匹配推荐，均选填',
      action: pill('清空', () {
        Haptics.tap();
        setState(() {
          for (final k in prefsFields.keys) {
            values[k] = '';
          }
          values['unknown'] = true;
        });
      }),
    );
  }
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

const briefs = <String, (String, String)>{};

class JobPage extends StatelessWidget {
  final Job j;
  final Widget? bookmark;
  const JobPage(this.j, {super.key, this.bookmark});
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final info = briefs[j.$1], url = sources[j.$1];
    return PageBody('岗位详情', [
      group([
        ListTile(
          leading: Logo(j.$1),
          title: Text(
            j.$1,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          trailing: bookmark,
        ),
        ListTile(
          title: Text(
            j.$2,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: p.textPrimary,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Wrap(
              spacing: 6,
              children: [
                MiniTag(j.$3),
                MiniTag(j.$4, fg: p.accentInk, bg: p.accentSoft),
              ],
            ),
          ),
        ),
      ]),
      if (info != null)
        for (final pair in [('岗位职责', info.$1), ('任职要求', info.$2)]) ...[
          gap,
          group([
            ListTile(
              leading: Icon(Icons.circle, color: p.accent, size: 10),
              title: Text(
                pair.$1,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: p.textPrimary,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                pair.$2,
                style: TextStyle(
                  height: 1.55,
                  fontSize: 15,
                  color: p.textSecondary,
                ),
              ),
            ),
          ]),
        ],
      if (url != null) ...[
        gap,
        group([
          ListTile(
            title: Text(
              '官方招聘入口',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            subtitle: Text(
              '具体职位信息以官网为准',
              style: TextStyle(color: p.textSecondary, fontSize: 12.5),
            ),
            trailing: pill(
              '招聘官网 ↗',
              () => openSite(context, url),
              selected: true,
            ),
          ),
        ]),
      ],
      gap,
      Row(
        spacing: 10,
        children: [
          Expanded(
            child: PressScale(
              scale: 0.96,
              haptic: true,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, '待投递'),
                child: const Text('加入待投递'),
              ),
            ),
          ),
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
    final p = paletteOf(context);
    final data = a.info;
    final url = data['link'] ?? '';
    final fields = [
      ('date', '记录日期', Icons.today),
      ('type', '招聘类型', Icons.work_outline),
      ('channel', '投递渠道', Icons.send_outlined),
      ('resume', '简历版本', Icons.article_outlined),
      ('salary', '薪资', Icons.payments_outlined),
      ('duties', '岗位职责', Icons.description_outlined),
      ('requirements', '任职要求', Icons.person_outline),
    ];
    final filled = fields.where(
      (f) => f.$1 == 'date' || (data[f.$1] ?? '').trim().isNotEmpty,
    );
    final missingCount = fields.length - filled.length;

    return PageBody('岗位快照', [
      identity(a.company, a.role, a.city),
      section('投递时的岗位信息', dotColor: p.accent),
      group([
        for (final (key, label, icon) in filled)
          ListTile(
            leading: Icon(icon, color: p.accent),
            title: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            subtitle: Text(
              (data[key] ?? '').isNotEmpty
                  ? data[key]!
                  : a.events.last['time']!,
              style: TextStyle(color: p.textSecondary),
            ),
          ),
        setting(
          Icons.link,
          '原始链接',
          url.isEmpty ? '未记录' : '查看链接',
          url.isEmpty ? null : () => openSite(context, url),
        ),
      ]),
      if (missingCount > 0)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            '其余 $missingCount 项未在投递时记录，可在详情页点击「编辑」补充。',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: p.textTertiary),
          ),
        ),
    ]);
  }
}

const news = <(String, String, String, String)>[];

class NewsPage extends StatefulWidget {
  const NewsPage({super.key});
  @override
  State<NewsPage> createState() => _NewsState();
}

class _NewsState extends State<NewsPage> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final filtered = news.where((e) => e.$2.contains(q));
    return PageBody('招聘公告', [
      findBox('搜索招聘公告', (v) => setState(() => q = v.trim())),
      section('最新发布', dotColor: p.stageWritten),
      group([
        if (filtered.isEmpty)
          ListTile(
            title: Text(
              news.isEmpty ? '暂无招聘公告' : '暂无匹配公告',
              style: TextStyle(color: p.textSecondary),
            ),
          ),
        for (final n in filtered)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: ListTile(
              leading: Logo(n.$1),
              title: Text(
                n.$2,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n.$3, style: TextStyle(color: p.textSecondary)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('2027-${n.$4}', style: TextStyle(color: p.textTertiary)),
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
    ], subtitle: '招聘信息请以官网为准');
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
    final p = paletteOf(context);
    final list = widget.saved.where(
      (j) => (j.$1 + j.$2).toLowerCase().contains(q),
    );
    return PageBody('我的收藏', [
      findBox('搜索公司或岗位', (v) => setState(() => q = v.trim().toLowerCase())),
      if (list.isEmpty) ...[
        heroArt(Icons.bookmark_outline),
        Center(
          child: Text(
            '暂无匹配的收藏',
            style: TextStyle(color: p.textSecondary),
          ),
        ),
      ],
      for (final expired in [false, true])
        if (list.any((j) => !jobs.contains(j) == expired)) ...[
          section(
            expired ? '已截止' : '可投递',
            dotColor: expired ? p.stageEnded : p.stageOffer,
          ),
          group([
            for (final j in list.where((j) => !jobs.contains(j) == expired))
              ListTile(
                leading: Logo(j.$1),
                title: Text(
                  j.$2,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '${j.$1} · ${j.$3} · ${j.$4}',
                  style: TextStyle(color: p.textSecondary, fontSize: 12.5),
                ),
                trailing: IconButton(
                  tooltip: '取消收藏',
                  icon: Icon(Icons.bookmark_rounded, color: p.accent),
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
      Center(
        child: Text(
          '收藏不会自动加入待投递。',
          style: TextStyle(color: p.textTertiary, fontSize: 12.5),
        ),
      ),
    ]);
  }
}
