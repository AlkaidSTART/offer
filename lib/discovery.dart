import 'dart:async';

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

Future<Set<String>?> pickJobTracks(
  BuildContext c,
  Set<String> initial, {
  Map<String, int> counts = const {},
}) {
  final picked = Set<String>.from(initial);
  return showModalBottomSheet<Set<String>>(
    context: c,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final p = paletteOf(context);
      return StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 14, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '选择意向方向',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '仅按需拉取所选方向岗位，节省流量且更精准',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Haptics.tap();
                          setModalState(() {
                            if (picked.length == jobTracks.length) {
                              picked.clear();
                            } else {
                              picked
                                ..clear()
                                ..addAll(jobTracks.map((t) => t.id));
                            }
                          });
                        },
                        child: Text(
                          picked.length == jobTracks.length ? '清空' : '全选',
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      for (final t in jobTracks)
                        CheckboxListTile(
                          value: picked.contains(t.id),
                          controlAffinity: ListTileControlAffinity.trailing,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          title: Row(
                            children: [
                              Text(
                                t.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                  color: p.textPrimary,
                                ),
                              ),
                              if ((counts[t.id] ?? 0) > 0) ...[
                                const SizedBox(width: 6),
                                MiniTag('${counts[t.id]}'),
                              ],
                            ],
                          ),
                          subtitle: Text(
                            t.hint,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: p.textSecondary,
                            ),
                          ),
                          onChanged: (checked) {
                            Haptics.tap();
                            setModalState(() {
                              if (checked == true) {
                                picked.add(t.id);
                              } else {
                                picked.remove(t.id);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        Haptics.success();
                        Navigator.pop(context, Set<String>.from(picked));
                      },
                      child: Text(
                        picked.isEmpty
                            ? '清空意向'
                            : '确认（已选 ${picked.length} 个方向）',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

String formatSelectedTracks(Set<String> tracks) {
  if (tracks.isEmpty) return '未选择';
  final names = [
    for (final t in jobTracks)
      if (tracks.contains(t.id)) t.name,
  ];
  if (names.length <= 2) return names.join('、');
  return '${names.take(2).join('、')} 等 ${names.length} 项';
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
  late Set<String> selectedTracks = {
    for (final item in (values['tracks'] is List ? values['tracks'] as List : const []))
      if (jobTrackById.containsKey(item.toString())) item.toString(),
  };

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final counts = ref.watch(catalog.select((c) => c.categoryCounts));
    return PageBody(
      '求职偏好',
      [
        group([
          setting(
            Icons.explore_outlined,
            '意向方向（按需拉取）',
            formatSelectedTracks(selectedTracks),
            () async {
              final next = await pickJobTracks(
                context,
                selectedTracks,
                counts: counts,
              );
              if (mounted && next != null) {
                setState(() => selectedTracks = next);
              }
            },
          ),
          if (selectedTracks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in jobTracks)
                    if (selectedTracks.contains(t.id))
                      MiniTag(t.name, fg: p.accentInk, bg: p.accentSoft),
                ],
              ),
            ),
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
          values['tracks'] = selectedTracks.toList();
          await ref.read(settings.notifier).put('prefs', values);
          if (selectedTracks.isNotEmpty) {
            unawaited(ref.read(catalog.notifier).ensureTracks(selectedTracks));
          }
          Haptics.success();
          if (context.mounted) Navigator.pop(context, true);
        }),
      ],
      subtitle: '仅在本机用于按需拉取与匹配推荐，均选填',
      action: pill('清空', () {
        Haptics.tap();
        setState(() {
          selectedTracks.clear();
          for (final k in prefsFields.keys) {
            values[k] = '';
          }
          values['unknown'] = true;
        });
      }),
    );
  }
}

bool matchesJob(Job j, Map prefs, {CatalogJob? detail}) {
  bool has(String key, String text, {bool empty = true}) {
    final words = (prefs[key] ?? '')
        .toString()
        .trim()
        .toLowerCase()
        .split(RegExp(r'[，、, ]+'))
        .where((s) => s.isNotEmpty);
    return words.isEmpty ? empty : words.any(text.toLowerCase().contains);
  }

  final rawTracks = prefs['tracks'];
  if (rawTracks is List && rawTracks.isNotEmpty && detail != null && detail.track.isNotEmpty) {
    final trackSet = rawTracks.map((e) => e.toString()).toSet();
    if (!trackSet.contains(detail.track)) return false;
  }

  final description =
      '${j.$2} ${detail?.displayTrack ?? ''} ${detail?.category ?? ''} ${detail?.duties ?? ''}';
  return has('目标城市', j.$3) &&
      has('求职类型', j.$4) &&
      has('岗位方向', description) &&
      has('技术关键词', description) &&
      !has('屏蔽公司', j.$1, empty: false) &&
      !has('排除关键词', j.$1 + j.$2, empty: false) &&
      prefs['unknown'] != false;
}

const briefs = <String, (String, String)>{};

class JobPage extends ConsumerStatefulWidget {
  final Job j;
  final Widget? bookmark;
  const JobPage(this.j, {super.key, this.bookmark});
  @override
  ConsumerState<JobPage> createState() => _JobPageState();
}

class _JobPageState extends ConsumerState<JobPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final detail = ref.read(catalog).detailFor(widget.j);
      if (detail != null && detail.needsDetailFetch) {
        ref.read(catalog.notifier).ensureDetail(detail);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.j;
    final p = paletteOf(context);
    final cat = ref.watch(catalog);
    final detail = cat.detailFor(j);
    final loadingDetail =
        detail != null &&
        detail.needsDetailFetch &&
        cat.loadingDetailSources.contains(detail.source);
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
          trailing: widget.bookmark,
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
                if (detail != null && detail.displayTrack.isNotEmpty)
                  MiniTag(detail.displayTrack),
                if (detail != null && detail.salary.isNotEmpty)
                  MiniTag(
                    detail.salary,
                    fg: p.stageOffer,
                    bg: p.stageOffer.withValues(alpha: 0.12),
                  ),
                if (detail != null && detail.platform.isNotEmpty)
                  MiniTag(detail.platform),
                if (detail != null &&
                    detail.category.isNotEmpty &&
                    detail.category != detail.displayTrack)
                  MiniTag(detail.category),
              ],
            ),
          ),
        ),
      ]),
      if (loadingDetail && duties.isEmpty && requirements.isEmpty) ...[
        gap,
        group([
          ListTile(
            leading: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: p.accent,
              ),
            ),
            title: Text(
              '正在按需加载岗位详情…',
              style: TextStyle(fontSize: 14, color: p.textSecondary),
            ),
          ),
        ]),
      ],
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
    final filtered = allNews
        .where(
          (e) =>
              e.title.toLowerCase().contains(q.toLowerCase()) ||
              e.company.toLowerCase().contains(q.toLowerCase()),
        )
        .toList(growable: false);
    return SliverPageBody('招聘公告', [
      SliverToBoxAdapter(
        child: findBox('搜索招聘公告', (v) => setState(() => q = v.trim())),
      ),
      SliverToBoxAdapter(child: section('最新发布', dotColor: p.stageWritten)),
      if (filtered.isEmpty)
        SliverToBoxAdapter(
          child: group([
            ListTile(
              title: Text(
                allNews.isEmpty ? '暂无招聘公告' : '暂无匹配公告',
                style: TextStyle(color: p.textSecondary),
              ),
            ),
          ]),
        )
      else
        virtualGlassSliver(
          context: context,
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final n = filtered[index];
            return Padding(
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
                        if ((n.url.isNotEmpty ? n.url : sources[n.company]) !=
                            null)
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
            );
          },
        ),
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
    final cat = ref.watch(catalog);
    final activeJobs = {...jobs, ...cat.jobs};
    final list = widget.saved
        .where((j) => (j.$1 + j.$2).toLowerCase().contains(q))
        .toList(growable: false);
    final activeList = list
        .where((j) => activeJobs.contains(j))
        .toList(growable: false);
    final expiredList = list
        .where((j) => !activeJobs.contains(j))
        .toList(growable: false);

    Widget buildFavoriteSliver(List<Job> items, {required bool expired}) =>
        virtualGlassSliver(
          context: context,
          itemCount: items.length,
          prototypeItem: ListTile(
            leading: const Logo('公司'),
            title: Text(
              '岗位名称',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            subtitle: Text(
              '公司 · 城市 · 类型',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: p.textSecondary, fontSize: 12.5),
            ),
            trailing: const SizedBox(width: 48, height: 48),
          ),
          itemBuilder: (context, index) {
            final j = items[index];
            final detail = cat.detailFor(j);
            return ListTile(
              leading: Logo(
                j.$1,
                source: detail?.platform ?? detail?.source ?? '',
              ),
              title: Text(
                j.$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              subtitle: Text(
                '${j.$1} · ${j.$3} · ${j.$4}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
            );
          },
        );

    return SliverPageBody('我的收藏', [
      SliverToBoxAdapter(
        child: findBox(
          '搜索公司或岗位',
          (v) => setState(() => q = v.trim().toLowerCase()),
        ),
      ),
      if (list.isEmpty)
        SliverToBoxAdapter(
          child: Column(
            children: [
              heroArt(Icons.bookmark_outline),
              Center(
                child: Text(
                  '暂无匹配的收藏',
                  style: TextStyle(color: p.textSecondary),
                ),
              ),
            ],
          ),
        ),
      if (activeList.isNotEmpty) ...[
        SliverToBoxAdapter(child: section('可投递', dotColor: p.stageOffer)),
        buildFavoriteSliver(activeList, expired: false),
      ],
      if (expiredList.isNotEmpty) ...[
        SliverToBoxAdapter(child: section('已截止', dotColor: p.stageEnded)),
        buildFavoriteSliver(expiredList, expired: true),
      ],
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Center(
            child: Text(
              '收藏不会自动加入待投递。',
              style: TextStyle(color: p.textTertiary, fontSize: 12.5),
            ),
          ),
        ),
      ),
    ]);
  }
}
