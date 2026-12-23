import 'dart:async';
import 'dart:math' show pi;

import 'package:animations/animations.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;

import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';
import 'details.dart';
import 'discovery.dart';
import 'settings.dart';
import 'transfer.dart';
import 'welcome.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [storage.overrideWithValue(prefs)],
      child: const MyApp(),
    ),
  );
}

final router = GoRouter(
  routes: [GoRoute(path: '/', builder: (c, s) => const Home())],
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) => ThemeData(
      brightness: b,
      colorScheme: ColorScheme.fromSeed(seedColor: ink, brightness: b),
      scaffoldBackgroundColor: b == Brightness.dark
          ? const Color(0xff0b0d14)
          : Colors.white,
      fontFamilyFallback: const ['PingFang SC', 'Noto Sans CJK SC'],
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor:
              b == Brightness.dark ? Colors.white : const Color(0xff1e293b),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: mint,
          foregroundColor: ink,
          minimumSize: const Size.fromHeight(54),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
    return MaterialApp.router(
      routerConfig: router,
      title: 'Offer',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('zh', 'CN')],
    );
  }
}

class Home extends ConsumerStatefulWidget {
  const Home({super.key});
  @override
  ConsumerState<Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<Home> {
  int tab = 0, prevTab = 0;
  String batch = batches.first, stage = '全部', city = '城市', kind = '类型';
  final searches = [TextEditingController(), TextEditingController()];
  final closed = <String>{};
  bool recommended = true;
  final saved = <Job>{};
  late bool welcome;
  late final ConfettiController confetti = ConfettiController(
    duration: const Duration(milliseconds: 1200),
  );
  Timer? confettiTimer;
  String? celebrationText;
  List<String> get groups => groupNames(ref.read(settings));
  List<String> get active =>
      batchNames(ref.read(settings))
          .where((n) => !(ref.read(settings)['past'] ?? []).contains(n))
          .toList();
  void bookmark(Job j) {
    setState(() {
      if (!saved.remove(j)) saved.add(j);
    });
    ref.read(storage)?.setStringList('ui.saved', saved.map(jobKey).toList());
  }

  Widget favoriteButton(Job j) => StatefulBuilder(
    builder: (c, refresh) {
      final active = saved.contains(j);
      return PressScale(
        scale: 0.85,
        haptic: true,
        child: IconButton(
          tooltip: '收藏岗位',
          onPressed: () {
            bookmark(j);
            refresh(() {});
          },
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Icon(
              active ? Icons.bookmark : Icons.bookmark_border,
              key: ValueKey(active),
              color: active ? green : null,
            ),
          ),
        ),
      );
    },
  );
  Future<void> showJob(Job j) async {
    final target = await pushPage<String>(
      context,
      JobPage(j, bookmark: favoriteButton(j)),
    );
    if (mounted && target != null) edit(job: j, target: target);
  }

  String jobKey(Job j) => [j.$1, j.$2, j.$3, j.$4].join('|');
  @override
  void initState() {
    super.initState();
    final prefs = ref.read(storage);
    final opts = ref.read(settings);
    Haptics.enabled = opts['haptics'] != false;
    welcome =
        opts['started'] != true && prefs?.getString('ui.preview.v1') == null;
    batch = opts['current'] ?? batches.first;
    final ids = prefs?.getStringList('ui.saved') ?? [];
    saved.addAll(jobs.where((j) => ids.contains(jobKey(j))));
  }

  @override
  void dispose() {
    confettiTimer?.cancel();
    dragging.dispose();
    confetti.dispose();
    for (final s in searches) {
      s.dispose();
    }
    super.dispose();
  }

  void selectTab(int i) {
    if (i == tab) return;
    Haptics.tap();
    setState(() {
      prevTab = tab;
      tab = i;
    });
  }

  Future<void> edit({Application? old, Job? job, String? target}) async {
    if (job != null && old == null) {
      final pending = ref
          .read(board)
          .where(
            (a) =>
                a.visible &&
                !a.archived &&
                a.stage == '待投递' &&
                a.company == job.$1 &&
                a.role == job.$2 &&
                a.city == job.$3 &&
                a.batch == (batch == '全部批次' ? active.first : batch),
          )
          .firstOrNull;
      if (pending != null) {
        if (target == '待投递') {
          notice(context, '该岗位已在待投递中');
          return;
        }
        old = pending;
      }
    }
    final result = await Navigator.push<Application>(
      context,
      sharedAxisRoute<Application>(
        EditPage(
          old: old,
          job: job,
          target: target,
          batch: batch == '全部批次' ? active.first : batch,
        ),
        type: SharedAxisTransitionType.scaled,
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      prevTab = tab;
      tab = 0;
      batch = result.batch;
      stage = '全部';
      closed.remove(result.stage);
      searches.first.clear();
    });
    if (result.stage == 'Offer') {
      Haptics.celebrate();
      confettiTimer?.cancel();
      setState(() => celebrationText = '恭喜斩获 ${result.company} Offer！');
      confetti.play();
      confettiTimer = Timer(const Duration(milliseconds: 2200), () {
        if (!mounted) return;
        confetti.stop(clearAllParticles: true);
        setState(() => celebrationText = null);
      });
    } else {
      Haptics.success();
    }
  }

  Widget batchButton() => pill(batch, () async {
    final b = await choose(context, '求职批次', ['全部批次', ...active], batch);
    if (mounted && b != null) setState(() => batch = b);
  }, icon: Icons.expand_more);
  Widget search(int i) => Glass(
    TextField(
      controller: searches[i],
      onChanged: (_) => setState(() {
        if (i == 0) {
          stage = '全部';
          closed.clear();
        }
      }),
      decoration: InputDecoration(
        hintText: '搜索公司或岗位',
        hintStyle: TextStyle(color: dark(context) ? Colors.white54 : muted),
        prefixIcon: Icon(
          Icons.search,
          color: dark(context) ? Colors.white60 : muted,
        ),
        border: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        suffixIcon: searches[i].text.isEmpty
            ? (i == 0
                  ? IconButton(
                      tooltip: '筛选阶段',
                      icon: Icon(
                        Icons.tune,
                        color: dark(context) ? Colors.white60 : muted,
                      ),
                      onPressed: () async {
                        Haptics.tick();
                        final choice = await choose(context, '筛选阶段', [
                          '全部',
                          ...groups,
                        ], stage);
                        if (choice != null && mounted) {
                          setState(() {
                            stage = choice;
                            closed.remove(choice);
                          });
                        }
                      },
                    )
                  : null)
            : IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  Haptics.tick();
                  setState(searches[i].clear);
                },
              ),
      ),
    ),
    radius: 30,
  );
  Widget strip(List<Widget> children) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(spacing: 8, children: children),
    ),
  );
  Widget record(Application a, {bool manage = false}) {
    final isDark = dark(context);
    final customColor = a.events.first['color'] == null
        ? null
        : Color(
            palette[(int.tryParse(a.events.first['color']!) ?? 0) %
                palette.length],
          );
    final accent = customColor ?? stageColor(a.stage);
    final highlightStage =
        a.stage.startsWith('面试') || a.stage.startsWith('Offer');
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
      leading: Logo(a.company),
      title: Text(
        a.company,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 16.5,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.white : headingInk,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          [a.role, a.city].where((s) => s.isNotEmpty).join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            color: isDark ? Colors.white60 : muted,
          ),
        ),
      ),
      trailing: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .32,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            highlightStage
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.20 : 0.09),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: accent.withValues(alpha: isDark ? 0.30 : 0.16),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      a.status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: customColor ??
                            (isDark ? const Color(0xff93c5fd) : accent),
                      ),
                    ),
                  )
                : Text(
                    a.status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: customColor ?? (isDark ? Colors.white70 : muted),
                    ),
                  ),
            if (!manage)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  a.time,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? Colors.white54
                        : const Color(0xff94a3b8),
                  ),
                ),
              ),
          ],
        ),
      ),
      onTap: () async {
        Haptics.tick();
        if (manage) {
          edit(old: a);
          return;
        }
        final update = await Navigator.push<bool>(
          context,
          sharedAxisRoute<bool>(Timeline(a)),
        );
        if (mounted && update == true) edit(old: a);
      },
    );
  }
  final dragging = ValueNotifier(false);
  Widget dragCard(Application a) => LongPressDraggable<Application>(
    data: a,
    onDragStarted: () {
      Haptics.impact();
      dragging.value = true;
    },
    onDragEnd: (_) => dragging.value = false,
    feedback: Material(
      color: Colors.transparent,
      child:
          Glass(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  Logo(a.company),
                  Text(
                    a.company,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            blur: true,
          ).animate().scale(
            begin: const Offset(0.95, 0.95),
            end: const Offset(1.04, 1.04),
            duration: 180.ms,
            curve: Curves.easeOutBack,
          ),
    ),
    childWhenDragging: Opacity(opacity: 0.35, child: record(a)),
    child: record(a),
  );
  Widget overview(List<Application> all) {
    final q = searches.first.text.toLowerCase().trim();
    final byStage = <String, List<Application>>{};
    final companies = <String>{};
    var total = 0;
    for (final a in all) {
      if (q.isNotEmpty && !(a.company + a.role).toLowerCase().contains(q)) {
        continue;
      }
      (byStage[a.stage] ??= []).add(a);
      companies.add(a.company);
      total++;
    }
    int count(String s) => s == '全部' ? total : byStage[s]?.length ?? 0;
    final order = [
      '全部',
      ...(ref.read(settings)['groups'] == null
          ? <String>['面试中', '已投递', 'Offer', '待投递', '笔试', '已结束']
          : groups),
    ];
    return CustomScrollView(
      key: const PageStorageKey('board'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 112),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverList.list(
                children: [
                  heading(
                    '我的投递',
                    subtitle: '${companies.length} 家公司 · $total 条记录',
                    action: batchButton(),
                  ),
                  search(0),
                  strip([
                    for (final s in {
                      '全部',
                      '面试中',
                      '已投递',
                      ['全部', '面试中', '已投递'].contains(stage) ? 'Offer' : stage,
                    })
                      pill(
                        '$s ${count(s)}',
                        () => setState(() {
                          stage = s;
                          closed.remove(s);
                        }),
                        selected: s == stage,
                      ),
                  ]),
                ],
              ),
              for (final s in order.skip(1))
                if ((stage == '全部' || stage == s) && count(s) > 0) ...[
                  SliverToBoxAdapter(
                    child: section(
                      '$s ${count(s)}',
                      open: !closed.contains(s),
                      onTap: () {
                        Haptics.tap();
                        setState(() {
                          if (!closed.remove(s)) closed.add(s);
                        });
                      },
                    ),
                  ),
                  ...stageRows(s, byStage[s]!),
                ],
              if (count(stage) == 0)
                SliverList.list(
                  children: [
                    heroArt(Icons.inbox_outlined),
                    Center(
                      child: Text(
                        q.isEmpty ? '还没有投递记录' : '没有匹配的岗位',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 21,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () {
                        Haptics.tap();
                        edit();
                      },
                      child: const Text('新增投递'),
                    ),
                    gap,
                    Glass(
                      TextButton(
                        onPressed: () {
                          Haptics.tick();
                          selectTab(1);
                        },
                        child: const Text('去发现岗位'),
                      ),
                      radius: 36,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Iterable<Widget> stageRows(String name, List<Application> rows) sync* {
    final open = !closed.contains(name);
    // Keep the size animation for short groups without laying out long lists.
    if (rows.length <= 8) {
      yield SliverToBoxAdapter(
        key: ValueKey(name),
        child: Collapsible(
          open: open,
          child: open
              ? group(rows.map(dragCard).toList())
              : const SizedBox.shrink(),
        ),
      );
    } else if (open) {
      yield DecoratedSliver(
        key: ValueKey(name),
        decoration: glassDecoration(context),
        sliver: SliverList.builder(
          itemCount: rows.length,
          itemBuilder: (context, index) => Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                if (index > 0)
                  Divider(
                    indent: 68,
                    endIndent: 16,
                    height: 1,
                    thickness: 0.7,
                    color: (dark(context)
                            ? Colors.white
                            : const Color(0xff0f172a))
                        .withValues(alpha: dark(context) ? 0.08 : 0.06),
                  ),
                dragCard(rows[index]),
              ],
            ),
          ),
        ),
      );
    }
  }

  Widget discovery() {
    final q = searches[1].text.trim().toLowerCase();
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
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 110),
      children: [
        heading(
          '发现岗位',
          subtitle: list.isEmpty ? '暂无岗位' : '${list.length} 个岗位',
          action: pill('求职偏好', () async {
            final done = await pushPage<bool>(context, const PreferencesPage());
            if (mounted && done == true) setState(() => recommended = true);
          }, icon: Icons.tune),
        ),
        search(1),
        strip([
          pill(
            '推荐',
            () => setState(() {
              recommended = true;
            }),
            selected: recommended,
          ),
          pill(
            '全部',
            () => setState(() {
              recommended = false;
            }),
            selected: !recommended,
          ),
          pill(city, () async {
            final s = await choose(context, '城市', [
              '城市',
              ...jobs.map((j) => j.$3).toSet(),
            ], city);
            if (mounted && s != null) setState(() => city = s);
          }, icon: Icons.expand_more),
          pill(kind, () async {
            final s = await choose(context, '招聘类型', [
              '类型',
              '校招',
              '社招',
              '实习',
            ], kind);
            if (mounted && s != null) setState(() => kind = s);
          }, icon: Icons.expand_more),
          pill('收藏', () async {
            final result = await pushPage<(Job, String)>(
              context,
              Favorites(saved, bookmark),
            );
            if (mounted && result != null) {
              edit(job: result.$1, target: result.$2);
            }
          }),
        ]),
        section(recommended ? '为你推荐' : '全部岗位'),
        group([
          if (list.isEmpty)
            ListTile(title: Text(jobs.isEmpty ? '暂无岗位' : '没有匹配的岗位')),
          for (final j in list)
            ListTile(
              leading: Logo(j.$1),
              title: Text(
                j.$2,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('${j.$1} · ${j.$3} · ${j.$4}'),
              trailing: favoriteButton(j),
              onTap: () => showJob(j),
            ),
        ]),
        if (q.isEmpty) ...[
          section('招聘公告'),
          group([
            if (news.isEmpty)
              ListTile(
                title: const Text('暂无招聘公告'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => pushPage(context, const NewsPage()),
              ),
            for (final n in news)
              ListTile(
                title: Text(n.$2),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => pushPage(context, const NewsPage()),
              ),
          ]),
        ],
      ],
    );
  }

  Widget management(List<Application> list) => ListView(
    key: const PageStorageKey('manage'),
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 112),
    children: [
      heading('投递管理', subtitle: '维护投递与面试进度', action: batchButton()),
      Row(
        spacing: 10,
        children: [
          for (final add in [true, false])
            Expanded(
              child: PressScale(
                scale: 0.96,
                haptic: true,
                child: Glass(
                  InkWell(
                    onTap: () async {
                      if (add || list.isEmpty) {
                        edit();
                        return;
                      }
                      final a = await showModalBottomSheet<Application>(
                        context: context,
                        showDragHandle: true,
                        builder: (c) => SafeArea(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: list.length,
                            itemBuilder: (context, index) {
                              final a = list[index];
                              return ListTile(
                                leading: Logo(a.company),
                                title: Text(a.company),
                                subtitle: Text(a.role),
                                onTap: () => Navigator.pop(c, a),
                              );
                            },
                          ),
                        ),
                      );
                      if (a != null && mounted) edit(old: a);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 23),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 9,
                        children: [
                          Icon(
                            add ? Icons.add_circle_outline : Icons.history,
                            color: green,
                            size: 31,
                          ),
                          Text(
                            add ? '新增投递' : '更新进度',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      section('最近更新'),
      group([
        if (list.isEmpty) const ListTile(title: Text('暂无记录')),
        for (final a in list.take(3)) record(a, manage: true),
      ]),
      section('管理工具'),
      group([
        setting(Icons.layers_outlined, '求职批次', '', () async {
          final chosen = await pushPage<String>(context, BatchesPage(batch));
          if (!mounted) return;
          final next =
              chosen ??
              (active.contains(batch) || batch == '全部批次'
                  ? batch
                  : active.first);
          setState(() => batch = next);
          ref.read(settings.notifier).put('current', next);
        }),
        setting(
          Icons.view_kanban_outlined,
          '看板与状态',
          '',
          () => pushPage(context, const BoardSettings()),
        ),
        setting(
          Icons.swap_vert,
          '数据导入与导出',
          '',
          () => pushPage(context, const TransferPage()),
        ),
        setting(
          Icons.archive_outlined,
          '已归档投递',
          '',
          () => pushPage(context, const ArchivePage()),
        ),
        setting(
          Icons.bar_chart,
          '求职统计',
          '',
          () => pushPage(context, Stats(batch)),
        ),
        setting(
          Icons.delete_outline,
          '回收站',
          '',
          () => pushPage(context, const ArchivePage(trash: true)),
        ),
        SwitchListTile.adaptive(
          secondary: const Icon(Icons.vibration, color: green),
          title: const Text(
            '触觉震动',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          value: ref.watch(settings)['haptics'] != false,
          onChanged: (v) {
            Haptics.enabled = v;
            ref.read(settings.notifier).put('haptics', v);
            if (v) Haptics.success();
          },
        ),
        setting(
          Icons.waving_hand_outlined,
          '使用引导',
          '',
          () => setState(() => welcome = true),
        ),
      ]),
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text('投递更改仅保存在本机', textAlign: TextAlign.center),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final opts = ref.watch(settings);
    Haptics.enabled = opts['haptics'] != false;
    if (welcome) {
      return Welcome(
        () => setState(() {
          welcome = false;
          batch = ref.read(settings)['current'] ?? batches.first;
          tab = 0;
        }),
      );
    }
    final list = tab == 1
        ? const <Application>[]
        : ref
              .watch(board)
              .where(
                (a) =>
                    a.visible &&
                    !a.archived &&
                    (batch == '全部批次' || a.batch == batch),
              )
              .toList();
    return Surface(
      Stack(
        children: [
          Positioned.fill(
            child: PageTransitionSwitcher(
              duration: const Duration(milliseconds: 280),
              reverse: tab < prevTab,
              transitionBuilder:
                  (child, primaryAnimation, secondaryAnimation) =>
                      SharedAxisTransition(
                        animation: primaryAnimation,
                        secondaryAnimation: secondaryAnimation,
                        transitionType: SharedAxisTransitionType.horizontal,
                        fillColor: Colors.transparent,
                        child: child,
                      ),
              child: KeyedSubtree(
                key: ValueKey(tab),
                child: switch (tab) {
                  0 => overview(list),
                  1 => discovery(),
                  _ => management(list),
                },
              ),
            ),
          ),
          if (celebrationText != null) ...[
            Align(
              alignment: Alignment.topCenter,
              child: IgnorePointer(
                child: ConfettiWidget(
                  confettiController: confetti,
                  blastDirection: pi / 2,
                  blastDirectionality: BlastDirectionality.explosive,
                  emissionFrequency: 0.08,
                  numberOfParticles: 18,
                  maxBlastForce: 22,
                  minBlastForce: 8,
                  gravity: 0.35,
                  colors: const [
                    mint,
                    green,
                    Color(0xffffba73),
                    Color(0xff58b9ec),
                    Color(0xffed93bc),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 24,
              right: 24,
              child: IgnorePointer(
                child: Center(
                  child:
                      Glass(
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 8,
                                children: [
                                  const Icon(
                                    Icons.workspace_premium,
                                    color: ink,
                                    size: 20,
                                  ),
                                  Flexible(
                                    child: Text(
                                      celebrationText!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: ink,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            color: mint.withValues(alpha: 0.94),
                            blur: true,
                            radius: 30,
                          )
                          .animate()
                          .fadeIn(duration: 240.ms, curve: Curves.easeOutCubic)
                          .slideY(
                            begin: -0.4,
                            end: 0,
                            duration: 300.ms,
                            curve: Curves.easeOutBack,
                          ),
                ),
              ),
            ),
          ],
          if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 96,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        (dark(context) ? const Color(0xff0b0d14) : Colors.white)
                            .withValues(alpha: 0),
                        (dark(context) ? const Color(0xff0b0d14) : Colors.white)
                            .withValues(alpha: 0.88),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 14,
              left: 12,
              right: 12,
              child: ValueListenableBuilder<bool>(
                valueListenable: dragging,
                builder: (context, isDragging, _) => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.94, end: 1.0).animate(anim),
                      child: child,
                    ),
                  ),
                  child: isDragging
                      ? Glass(
                          key: const ValueKey('drag-bar'),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final s in groups)
                                DragTarget<Application>(
                                  onWillAcceptWithDetails: (_) {
                                    Haptics.tick();
                                    return true;
                                  },
                                  onAcceptWithDetails: (d) {
                                    Haptics.impact();
                                    edit(old: d.data, target: s);
                                  },
                                  builder: (c, items, _) {
                                    final hovering = items.isNotEmpty;
                                    return AnimatedScale(
                                      scale: hovering ? 1.1 : 1.0,
                                      duration: const Duration(
                                        milliseconds: 160,
                                      ),
                                      curve: Curves.easeOutBack,
                                      child: AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 160,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 14,
                                        ),
                                        decoration: BoxDecoration(
                                          color: hovering
                                              ? mint
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                        ),
                                        child: Text(
                                          s,
                                          style: TextStyle(
                                            fontWeight: hovering
                                                ? FontWeight.bold
                                                : FontWeight.w500,
                                            color: hovering ? ink : null,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                          blur: true,
                        )
                      : LiquidTabBar(
                          key: const ValueKey('nav-bar'),
                          index: tab,
                          onChanged: selectTab,
                          accent: mint,
                          ink: ink,
                          activeTint: green,
                          items: const [
                            LiquidTabItem(
                              label: '进度',
                              icon: CupertinoIcons.layers,
                              activeIcon: CupertinoIcons.layers_fill,
                            ),
                            LiquidTabItem(
                              label: '发现',
                              icon: CupertinoIcons.compass,
                              activeIcon: CupertinoIcons.compass_fill,
                            ),
                            LiquidTabItem(
                              label: '管理',
                              icon: CupertinoIcons.briefcase,
                              activeIcon: CupertinoIcons.briefcase_fill,
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
