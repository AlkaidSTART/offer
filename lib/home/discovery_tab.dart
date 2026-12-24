import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../discovery.dart';
import '../glass.dart';
import '../haptics.dart';
import '../model.dart';

class DiscoveryTab extends ConsumerWidget {
  final String searchQuery;
  final bool recommended;
  final String city;
  final String kind;
  final Set<Job> saved;
  final Widget searchField;
  final ValueChanged<bool> onRecommendedChanged;
  final ValueChanged<String> onCityChanged;
  final ValueChanged<String> onKindChanged;
  final ValueChanged<Job> onBookmark;
  final Widget Function(Job) favoriteButton;
  final ValueChanged<Job> onShowJob;
  final void Function({
    Job? job,
    String? target,
    String? presetCompany,
    String? presetLink,
  })
  onEdit;

  const DiscoveryTab({
    super.key,
    required this.searchQuery,
    required this.recommended,
    required this.city,
    required this.kind,
    required this.saved,
    required this.searchField,
    required this.onRecommendedChanged,
    required this.onCityChanged,
    required this.onKindChanged,
    required this.onBookmark,
    required this.favoriteButton,
    required this.onShowJob,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = paletteOf(context);
    final q = searchQuery.trim().toLowerCase();
    final Map prefs =
        ref.read(settings)['prefs'] ??
        {'技术关键词': ref.read(storage)?.getString('ui.keywords') ?? ''};
    final list = jobs
        .where(
          (j) =>
              (city == '城市' || city == j.$3) &&
              (kind == '类型' || kind == j.$4) &&
              (j.$1 + j.$2).toLowerCase().contains(q) &&
              (!recommended || matchesJob(j, prefs)),
        )
        .toList();
    if (recommended && prefs['关注公司'] != null) {
      int priority(Job j) => prefs['关注公司'].toString().contains(j.$1) ? 0 : 1;
      list.sort((a, b) => priority(a) - priority(b));
    }

    return ListView(
      key: const PageStorageKey('discover'),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 118),
      children: [
        heading(
          '发现岗位',
          subtitle: list.isEmpty ? '暂无岗位' : '${list.length} 个岗位',
          action: pill('求职偏好', () async {
            final done = await pushPage<bool>(context, const PreferencesPage());
            if (done == true) onRecommendedChanged(true);
          }, icon: Icons.tune_rounded),
        ),
        searchField,
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                pill(
                  '推荐',
                  () => onRecommendedChanged(true),
                  selected: recommended,
                ),
                pill(
                  '全部',
                  () => onRecommendedChanged(false),
                  selected: !recommended,
                ),
                pill(city, () async {
                  final s = await choose(context, '城市', [
                    '城市',
                    ...jobs.map((j) => j.$3).toSet(),
                  ], city);
                  if (s != null) onCityChanged(s);
                }, icon: Icons.expand_more_rounded),
                pill(kind, () async {
                  final s = await choose(context, '招聘类型', [
                    '类型',
                    '校招',
                    '社招',
                    '实习',
                  ], kind);
                  if (s != null) onKindChanged(s);
                }, icon: Icons.expand_more_rounded),
                pill(saved.isEmpty ? '收藏' : '收藏 ${saved.length}', () async {
                  final result = await pushPage<(Job, String)>(
                    context,
                    Favorites(saved, onBookmark),
                  );
                  if (result != null) {
                    onEdit(job: result.$1, target: result.$2);
                  }
                }),
              ],
            ),
          ),
        ),
        section(recommended ? '为你推荐' : '全部岗位'),
        if (list.isEmpty)
          Glass(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                children: [
                  Icon(
                    Icons.travel_explore_rounded,
                    color: p.textSecondary,
                    size: 28,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    jobs.isEmpty ? '暂无岗位' : '没有匹配的岗位',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    jobs.isEmpty
                        ? '可先通过下方官方招聘通道投递，并一键记录到看板'
                        : '试试放宽筛选条件或切换到「全部」',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      pill(
                        '手动新增投递',
                        () => onEdit(),
                        selected: true,
                        icon: Icons.add_rounded,
                      ),
                      pill(
                        '设置求职偏好',
                        () => pushPage(context, const PreferencesPage()),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )
        else
          group([
            for (final j in list)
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
                  style: TextStyle(color: p.textSecondary, fontSize: 13),
                ),
                trailing: favoriteButton(j),
                onTap: () => onShowJob(j),
              ),
          ]),
        if (q.isEmpty) ...[
          section(
            '官方招聘直达',
            dotColor: p.stageApplied,
            trailing: const MiniTag('官网为准'),
          ),
          group([
            for (final entry in sources.entries)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                leading: Logo(entry.key),
                title: Text(
                  entry.key,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    color: p.textPrimary,
                  ),
                ),
                subtitle: Text(
                  entry.value.replaceFirst('https://', ''),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: p.textTertiary),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    pill(
                      '记录',
                      () => onEdit(
                        presetCompany: entry.key,
                        presetLink: entry.value,
                      ),
                      selected: true,
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: '打开官网',
                      icon: Icon(
                        Icons.open_in_new_rounded,
                        size: 19,
                        color: p.textSecondary,
                      ),
                      onPressed: () {
                        Haptics.tick();
                        openSite(context, entry.value);
                      },
                    ),
                  ],
                ),
                onTap: () {
                  Haptics.tick();
                  openSite(context, entry.value);
                },
              ),
          ]),
          section('招聘公告', dotColor: p.stageWritten),
          group([
            if (news.isEmpty)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                leading: Icon(
                  Icons.campaign_outlined,
                  size: 20,
                  color: p.textSecondary,
                ),
                minLeadingWidth: 24,
                title: Text(
                  '暂无招聘公告',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 15,
                    color: p.textSecondary,
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: p.textTertiary,
                ),
                onTap: () => pushPage(context, const NewsPage()),
              ),
            for (final n in news)
              ListTile(
                title: Text(n.$2),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => pushPage(context, const NewsPage()),
              ),
          ]),
        ],
      ],
    );
  }
}
