import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog.dart';
import '../discovery.dart';
import '../glass.dart';
import '../haptics.dart';
import '../model.dart';
import '../router.dart';

class DiscoveryTab extends ConsumerWidget {
  final String searchQuery;
  final bool recommended;
  final String city;
  final String kind;
  final String platform;
  final Set<Job> saved;
  final Widget searchField;
  final ValueChanged<bool> onRecommendedChanged;
  final ValueChanged<String> onCityChanged;
  final ValueChanged<String> onKindChanged;
  final ValueChanged<String> onPlatformChanged;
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
    required this.platform,
    required this.saved,
    required this.searchField,
    required this.onRecommendedChanged,
    required this.onCityChanged,
    required this.onKindChanged,
    required this.onPlatformChanged,
    required this.onBookmark,
    required this.favoriteButton,
    required this.onShowJob,
    required this.onEdit,
  });

  String _formatUpdatedAt(DateTime dt) {
    final local = dt.toLocal();
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$m-$d $h:$min';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = paletteOf(context);
    final cat = ref.watch(catalog);
    final allJobs = cat.jobs.isNotEmpty ? cat.jobs : jobs;
    final allNews = cat.news;
    final q = searchQuery.trim().toLowerCase();
    final allSettings = ref.watch(settings);
    final savedPrefs = allSettings['prefs'];
    final Map prefs =
        savedPrefs ??
        {'技术关键词': ref.read(storage)?.getString('ui.keywords') ?? ''};
    final selectedTracks = selectedTracksFromSettings(allSettings);
    final needsTrackOnboarding =
        cat.supportsCategoryShards &&
        selectedTracks.isEmpty &&
        cat.items.isEmpty &&
        !cat.loading;

    Future<void> saveTracksAndLoad(Set<String> nextTracks) async {
      final nextPrefs = Map<String, dynamic>.from(prefs);
      nextPrefs['tracks'] = nextTracks.toList();
      await ref.read(settings.notifier).put('prefs', nextPrefs);
      if (nextTracks.isNotEmpty) {
        await ref.read(catalog.notifier).ensureTracks(nextTracks);
      }
    }

    final platforms = <String>{
      for (final j in allJobs)
        if ((cat.detailFor(j)?.platform ?? '').isNotEmpty)
          cat.detailFor(j)!.platform,
      if (platform != '平台') platform,
    };
    final list = allJobs
        .where((j) {
          final detail = cat.detailFor(j);
          return (city == '城市' || city == j.$3) &&
              (kind == '类型' || kind == j.$4) &&
              (platform == '平台' || detail?.platform == platform) &&
              (j.$1 + j.$2 + (detail?.displayTrack ?? ''))
                  .toLowerCase()
                  .contains(q) &&
              (!recommended || matchesJob(j, prefs, detail: detail));
        })
        .toList();
    if (recommended && prefs['关注公司'] != null) {
      int priority(Job j) => prefs['关注公司'].toString().contains(j.$1) ? 0 : 1;
      list.sort((a, b) => priority(a) - priority(b));
    }

    final subtitle = cat.loading && allJobs.isEmpty
        ? '正在同步最新岗位…'
        : needsTrackOnboarding
        ? (cat.totalRemoteJobs > 0
              ? '共 ${cat.totalRemoteJobs} 个在招岗位 · 先选意向按需加载'
              : '先选求职方向，按需拉取最新岗位')
        : list.isEmpty
        ? (cat.error ?? '暂无岗位')
        : cat.generatedAt != null
        ? '${list.length} 个岗位 · 更新于 ${_formatUpdatedAt(cat.generatedAt!)}'
        : '${list.length} 个岗位';

    return RefreshIndicator(
      onRefresh: () async {
        Haptics.tick();
        final ok = await ref.read(catalog.notifier).refresh(force: true);
        if (context.mounted) {
          notice(context, ok ? '已同步最新岗位目录' : '同步失败，请检查网络后重试');
        }
      },
      child: CustomScrollView(
        key: const PageStorageKey('discover'),
        scrollCacheExtent: const ScrollCacheExtent.pixels(480),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 118),
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverList.list(
                  children: [
                    heading(
                      '发现岗位',
                      subtitle: subtitle,
                      action: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          pill(
                            cat.loading ? '同步中' : '刷新',
                            () async {
                              if (cat.loading) return;
                              Haptics.tick();
                              final ok = await ref
                                  .read(catalog.notifier)
                                  .refresh(force: true);
                              if (context.mounted) {
                                notice(
                                  context,
                                  ok ? '已同步最新岗位目录' : '同步失败，请稍后重试',
                                );
                              }
                            },
                            icon: Icons.sync_rounded,
                          ),
                          const SizedBox(width: 6),
                          pill('求职偏好', () async {
                            final done = await context.pushPreferences();
                            if (done == true) onRecommendedChanged(true);
                          }, icon: Icons.tune_rounded),
                        ],
                      ),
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
                              selectedTracks.isEmpty
                                  ? '选方向'
                                  : '方向(${selectedTracks.length})',
                              () async {
                                final next = await pickJobTracks(
                                  context,
                                  selectedTracks,
                                  counts: cat.categoryCounts,
                                );
                                if (next != null) {
                                  await saveTracksAndLoad(next);
                                  if (next.isNotEmpty) {
                                    onRecommendedChanged(true);
                                  }
                                }
                              },
                              selected: selectedTracks.isNotEmpty,
                              icon: Icons.explore_outlined,
                            ),
                            pill(
                              '推荐',
                              () => onRecommendedChanged(true),
                              selected: recommended,
                            ),
                            pill(
                              '全部',
                              () {
                                onRecommendedChanged(false);
                                if (cat.supportsCategoryShards &&
                                    cat.loadedTracks.length <
                                        cat.categories.length) {
                                  unawaited(
                                    ref.read(catalog.notifier).loadAllTracks(),
                                  );
                                }
                              },
                              selected: !recommended,
                            ),
                            pill(
                              city,
                              () async {
                                final s = await choose(context, '城市', [
                                  '城市',
                                  ...allJobs.map((j) => j.$3).toSet(),
                                ], city);
                                if (s != null) onCityChanged(s);
                              },
                              selected: city != '城市',
                              icon: Icons.expand_more_rounded,
                            ),
                            pill(
                              kind,
                              () async {
                                final s = await choose(context, '招聘类型', [
                                  '类型',
                                  '校招',
                                  '社招',
                                  '实习',
                                ], kind);
                                if (s != null) onKindChanged(s);
                              },
                              selected: kind != '类型',
                              icon: Icons.expand_more_rounded,
                            ),
                            pill(
                              platform,
                              () async {
                                final s = await choose(context, '招聘平台', [
                                  '平台',
                                  ...platforms,
                                ], platform);
                                if (s != null) onPlatformChanged(s);
                              },
                              selected: platform != '平台',
                              icon: Icons.expand_more_rounded,
                            ),
                            pill(
                              saved.isEmpty ? '收藏' : '收藏 ${saved.length}',
                              () async {
                                final result = await context.pushFavorites(
                                  saved,
                                  onBookmark,
                                );
                                if (result != null) {
                                  onEdit(job: result.$1, target: result.$2);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    section(recommended ? '为你推荐' : '全部岗位'),
                  ],
                ),
                if (needsTrackOnboarding)
                  SliverToBoxAdapter(
                    child: Glass(
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const IconBadge(
                                  Icons.explore_outlined,
                                  size: 40,
                                  iconSize: 20,
                                  radius: 12,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '先选你的求职方向',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '按所选方向按需拉取岗位，省流量、不刷无关职位',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: p.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final t in jobTracks)
                                  pill(
                                    (cat.categoryCounts[t.id] ?? 0) > 0
                                        ? '${t.name} ${cat.categoryCounts[t.id]}'
                                        : t.name,
                                    () async {
                                      Haptics.tap();
                                      await saveTracksAndLoad({t.id});
                                      onRecommendedChanged(true);
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                pill(
                                  '多选意向方向',
                                  () async {
                                    final next = await pickJobTracks(
                                      context,
                                      selectedTracks,
                                      counts: cat.categoryCounts,
                                    );
                                    if (next != null && next.isNotEmpty) {
                                      await saveTracksAndLoad(next);
                                      onRecommendedChanged(true);
                                    }
                                  },
                                  selected: true,
                                  icon: Icons.checklist_rounded,
                                ),
                                pill(
                                  '先看全部方向',
                                  () {
                                    onRecommendedChanged(false);
                                    unawaited(
                                      ref
                                          .read(catalog.notifier)
                                          .loadAllTracks(),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else if (list.isEmpty)
                  SliverToBoxAdapter(
                    child: Glass(
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 24,
                        ),
                        child: Column(
                          children: [
                            const IconBadge(
                              Icons.travel_explore_rounded,
                              size: 46,
                              iconSize: 22,
                              radius: 14,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              cat.loading && allJobs.isEmpty
                                  ? '正在拉取最新岗位…'
                                  : allJobs.isEmpty
                                  ? '暂无岗位'
                                  : '没有匹配的岗位',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              allJobs.isEmpty
                                  ? '下拉或点击下方按钮同步每日抓取的公开岗位，也可直接从官网入口投递'
                                  : '试试放宽筛选条件或切换到「全部」',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                if (allJobs.isEmpty)
                                  pill(
                                    cat.loading ? '同步中…' : '立即同步岗位',
                                    () {
                                      if (!cat.loading) {
                                        ref
                                            .read(catalog.notifier)
                                            .refresh(force: true);
                                      }
                                    },
                                    selected: true,
                                    icon: Icons.sync_rounded,
                                  ),
                                if (city != '城市' ||
                                    kind != '类型' ||
                                    platform != '平台')
                                  pill(
                                    '重置筛选',
                                    () {
                                      onCityChanged('城市');
                                      onKindChanged('类型');
                                      onPlatformChanged('平台');
                                    },
                                    icon: Icons.restart_alt_rounded,
                                  ),
                                pill(
                                  '手动新增投递',
                                  () => onEdit(),
                                  selected: allJobs.isNotEmpty,
                                  icon: Icons.add_rounded,
                                ),
                                pill(
                                  '设置求职偏好',
                                  () => context.pushPreferences(),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  virtualGlassSliver(
                    context: context,
                    itemCount: list.length,
                    dividerIndent: 68,
                    dividerEndIndent: 16,
                    prototypeItem: _DiscoveryJobRow(
                      company: '公司名称',
                      title: '岗位名称',
                      meta: '公司 · 城市 · 社招 · 薪资',
                      source: '',
                      trailing: const SizedBox(width: 48, height: 48),
                      onTap: () {},
                    ),
                    itemBuilder: (context, index) {
                      final j = list[index];
                      final detail = cat.detailFor(j);
                      final meta = [
                        j.$1,
                        j.$3,
                        j.$4,
                        if (detail != null && detail.salary.isNotEmpty)
                          detail.salary,
                        if (detail != null && detail.platform.isNotEmpty)
                          detail.platform,
                      ].join(' · ');
                      return _DiscoveryJobRow(
                        company: j.$1,
                        title: j.$2,
                        meta: meta,
                        source: detail?.platform ?? detail?.source ?? '',
                        trailing: favoriteButton(j),
                        onTap: () => onShowJob(j),
                      );
                    },
                  ),
                if (q.isEmpty)
                  SliverList.list(
                    children: [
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
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textTertiary,
                              ),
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
                      section(
                        '招聘平台直达',
                        dotColor: p.stageInterview,
                        trailing: const MiniTag('综合/校招'),
                      ),
                      group([
                        for (final entry in platformSources.entries)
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
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textTertiary,
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: '打开平台',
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
                            onTap: () {
                              Haptics.tick();
                              openSite(context, entry.value);
                            },
                          ),
                      ]),
                      section('招聘公告', dotColor: p.stageWritten),
                      if (allNews.isEmpty && news.isEmpty)
                        group([
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            leading: const IconBadge(
                              Icons.campaign_outlined,
                              size: 36,
                              iconSize: 18,
                              radius: 11,
                            ),
                            title: Text(
                              '暂无招聘公告',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14.5,
                                color: p.textSecondary,
                              ),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: p.textTertiary,
                            ),
                            onTap: () => context.pushNews(),
                          ),
                        ]),
                    ],
                  ),
                if (q.isEmpty && (allNews.isNotEmpty || news.isNotEmpty))
                  virtualGlassSliver(
                    context: context,
                    itemCount: allNews.length + news.length,
                    prototypeItem: const ListTile(
                      leading: Logo('公司'),
                      title: Text(
                        '招聘公告标题',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Icon(Icons.chevron_right_rounded),
                    ),
                    itemBuilder: (context, index) {
                      if (index < allNews.length) {
                        final n = allNews[index];
                        return ListTile(
                          leading: Logo(n.company),
                          title: Text(
                            n.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => context.pushNews(),
                        );
                      }
                      final n = news[index - allNews.length];
                      return ListTile(
                        title: Text(
                          n.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.pushNews(),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscoveryJobRow extends StatelessWidget {
  final String company;
  final String title;
  final String meta;
  final String source;
  final Widget trailing;
  final VoidCallback onTap;

  const _DiscoveryJobRow({
    required this.company,
    required this.title,
    required this.meta,
    required this.source,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Logo(company, source: source),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 13,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            trailing,
          ],
        ),
      ),
    );
  }
}
