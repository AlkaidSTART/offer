import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'catalog.dart';
import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';
import 'router.dart';

const sources = {
  '字节跳动': 'https://jobs.bytedance.com/',
  '微信': 'https://careers.tencent.com/',
  '腾讯': 'https://join.qq.com/',
  '美团': 'https://zhaopin.meituan.com/',
  '百度': 'https://talent.baidu.com/',
  '小米': 'https://hr.xiaomi.com/',
  '网易': 'https://hr.163.com/',
};

const platformSources = {
  'BOSS 直聘': 'https://www.zhipin.com/',
  '猎聘': 'https://www.liepin.com/',
  '智联招聘': 'https://www.zhaopin.com/',
  '牛客': 'https://www.nowcoder.com/jobs/fulltime/center',
  '国家大学生就业平台': 'https://www.ncss.cn/student/jobs/index.html',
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
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 4,
            ),
            secondary: const IconBadge(
              Icons.money_off_csred_outlined,
              size: 36,
              iconSize: 18,
              radius: 11,
            ),
            title: Text(
              '保留薪资未知岗位',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14.5,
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

class JobPage extends ConsumerWidget {
  final Job j;
  final Widget? bookmark;
  const JobPage(this.j, {super.key, this.bookmark});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = paletteOf(context);
    final detail = ref.watch(catalog).detailFor(j);
    final fallbackInfo = briefs[j.$1];
    final duties = (detail?.duties.isNotEmpty ?? false)
        ? detail!.duties
        : (fallbackInfo?.$1 ?? '');
    final requirements = (detail?.requirements.isNotEmpty ?? false)
        ? detail!.requirements
        : (fallbackInfo?.$2 ?? '');
    final url = (detail?.url.isNotEmpty ?? false)
        ? detail!.url
        : sources[j.$1];
    final extraCities = detail != null && detail.cities.length > 1
        ? detail.cities.join(' / ')
        : null;
    return PageBody('岗位详情', [
      group([
        ListTile(
          leading: Logo(
            j.$1,
            source: detail?.platform ?? detail?.source ?? '',
          ),
          title: Text(
            j.$1,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          subtitle: detail != null && detail.updatedAt.isNotEmpty
              ? Text(
                  '更新于 ${detail.updatedAt}',
                  style: TextStyle(fontSize: 12, color: p.textTertiary),
                )
              : null,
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
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                MiniTag(extraCities ?? j.$3),
                MiniTag(j.$4, fg: p.accentInk, bg: p.accentSoft),
                if (detail != null && detail.salary.isNotEmpty)
                  MiniTag(detail.salary, fg: p.stageOffer, bg: p.stageOffer.withValues(alpha: 0.12)),
                if (detail != null && detail.platform.isNotEmpty)
                  MiniTag(detail.platform),
                if (detail != null && detail.category.isNotEmpty)
                  MiniTag(detail.category),
              ],
            ),
          ),
        ),
      ]),
      for (final pair in [
        if (duties.isNotEmpty) ('岗位职责', duties),
        if (requirements.isNotEmpty) ('任职要求', requirements),
      ]) ...[
        gap,
        group([
          ListTile(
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
      identity(a.company, a.role, a.city, source: logoSourceFor(a)),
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

class NewsPage extends ConsumerStatefulWidget {
  const NewsPage({super.key});
  @override
  ConsumerState<NewsPage> createState() => _NewsState();
}

class _NewsState extends ConsumerState<NewsPage> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final liveNews = ref.watch(catalog).news;
    final allNews = [
      ...liveNews,
      for (final n in news)
        CatalogNews(
          company: n.$1,
          title: n.$2,
          summary: n.$3,
          date: n.$4,
          url: sources[n.$1] ?? '',
        ),
    ];
    final filtered = allNews.where(
      (e) =>
          e.title.toLowerCase().contains(q.toLowerCase()) ||
          e.company.toLowerCase().contains(q.toLowerCase()),
    );
    return PageBody('招聘公告', [
      findBox('搜索招聘公告', (v) => setState(() => q = v.trim())),
      section('最新发布', dotColor: p.stageWritten),
      group([
        if (filtered.isEmpty)
          ListTile(
            title: Text(
              allNews.isEmpty ? '暂无招聘公告' : '暂无匹配公告',
              style: TextStyle(color: p.textSecondary),
            ),
          ),
        for (final n in filtered)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: ListTile(
              leading: Logo(n.company),
              title: Text(
                n.title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (n.summary.isNotEmpty)
                    Text(n.summary, style: TextStyle(color: p.textSecondary)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (n.date.isNotEmpty)
                        Text(n.date, style: TextStyle(color: p.textTertiary)),
                      if ((n.url.isNotEmpty ? n.url : sources[n.company]) != null)
                        pill(
                          '查看原文 ↗',
                          () => openSite(
                            context,
                            n.url.isNotEmpty ? n.url : sources[n.company]!,
                          ),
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

class Favorites extends ConsumerStatefulWidget {
  final Set<Job> saved;
  final void Function(Job) toggle;
  const Favorites(this.saved, this.toggle, {super.key});
  @override
  ConsumerState<Favorites> createState() => _FavoritesState();
}

class _FavoritesState extends ConsumerState<Favorites> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final activeJobs = {...jobs, ...ref.watch(catalog).jobs};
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
        if (list.any((j) => !activeJobs.contains(j) == expired)) ...[
          section(
            expired ? '已截止' : '可投递',
            dotColor: expired ? p.stageEnded : p.stageOffer,
          ),
          group([
            for (final j in list.where((j) => !activeJobs.contains(j) == expired))
              ListTile(
                leading: Logo(
                  j.$1,
                  source: () {
                    final d = ref.watch(catalog).detailFor(j);
                    return d?.platform ?? d?.source ?? '';
                  }(),
                ),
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
                        final action = await context.pushJob(j);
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
