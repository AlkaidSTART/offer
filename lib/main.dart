import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;

import 'glass.dart';
import 'model.dart';
import 'details.dart';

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
          ? const Color(0xff121917)
          : const Color(0xfff8f7f6),
      fontFamilyFallback: const ['PingFang SC', 'Noto Sans CJK SC'],
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: b == Brightness.dark ? Colors.white : Colors.black87,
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
  int tab = 0;
  String batch = batches.first, stage = '全部', city = '城市', kind = '类型';
  final searches = [TextEditingController(), TextEditingController()];
  final closed = <String>{};
  bool recommended = true, onlySaved = false;
  final saved = <Job>{};
  String keywords = '';
  String jobKey(Job j) => [j.$1, j.$2, j.$3, j.$4].join('|');
  @override
  void initState() {
    super.initState();
    final prefs = ref.read(storage);
    keywords = prefs?.getString('ui.keywords') ?? '';
    final ids = prefs?.getStringList('ui.saved') ?? [];
    saved.addAll(jobs.where((j) => ids.contains(jobKey(j))));
  }

  @override
  void dispose() {
    for (final s in searches) {
      s.dispose();
    }
    super.dispose();
  }

  void selectTab(int i) => setState(() => tab = i);
  Future<void> edit({Application? old, Job? job, String? target}) async {
    final result = await Navigator.push<Application>(
      context,
      MaterialPageRoute(
        builder: (_) => EditPage(
          old: old,
          job: job,
          target: target,
          batch: batch == '全部批次' ? batches.first : batch,
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      tab = 0;
      batch = result.batch;
      stage = '全部';
      closed.remove(result.stage);
      searches.first.clear();
    });
  }

  Widget batchButton() => pill(batch, () async {
    final b = await choose(context, '求职批次', ['全部批次', ...batches], batch);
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
        prefixIcon: const Icon(Icons.search),
        border: InputBorder.none,
        suffixIcon: searches[i].text.isEmpty
            ? (i == 0
                  ? IconButton(
                      tooltip: '筛选阶段',
                      icon: const Icon(Icons.tune),
                      onPressed: () async {
                        final choice = await choose(context, '筛选阶段', [
                          '全部',
                          ...stages,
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
                onPressed: () => setState(searches[i].clear),
              ),
      ),
    ),
    blur: true,
    radius: 30,
  );
  Widget strip(List<Widget> children) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(spacing: 8, children: children),
    ),
  );
  Widget record(Application a, {bool manage = false}) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
    leading: Logo(a.company),
    title: Text(
      a.company,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    ),
    subtitle: Text(
      [a.role, a.city].where((s) => s.isNotEmpty).join(' · '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * .29,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            a.status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          if (!manage)
            Text(
              a.time,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    ),
    onTap: () async {
      if (manage) {
        edit(old: a);
        return;
      }
      final update = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => Timeline(a)),
      );
      if (mounted && update == true) edit(old: a);
    },
  );
  bool dragging = false;
  Widget dragCard(Application a) => LongPressDraggable<Application>(
    data: a,
    onDragStarted: () => setState(() => dragging = true),
    onDragEnd: (_) => setState(() => dragging = false),
    feedback: Material(
      color: Colors.transparent,
      child: Glass(
        Padding(padding: const EdgeInsets.all(16), child: Text(a.company)),
      ),
    ),
    child: record(a),
  );
  Widget overview(List<Application> all) {
    final q = searches.first.text.toLowerCase().trim();
    final list = all
        .where((a) => (a.company + a.role).toLowerCase().contains(q))
        .toList();
    const order = ['全部', '面试中', '已投递', 'Offer', '待投递', '笔试', '已结束'];
    List<Application> inStage(String s) =>
        list.where((a) => s == '全部' || a.stage == s).toList();
    return ListView(
      key: const PageStorageKey('board'),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 112),
      children: [
        heading(
          '我的投递',
          subtitle:
              '${list.map((e) => e.company).toSet().length} 家公司 · ${list.length} 条记录',
          action: batchButton(),
        ),
        search(0),
        strip([
          for (final s in {
            ...order.take(3),
            order.take(4).contains(stage) ? 'Offer' : stage,
          })
            pill(
              '$s ${inStage(s).length}',
              () => setState(() {
                stage = s;
                closed.remove(s);
              }),
              selected: s == stage,
            ),
        ]),
        for (final s in order.skip(1))
          if ((stage == '全部' || stage == s) && inStage(s).isNotEmpty) ...[
            section(
              '$s ${inStage(s).length}',
              open: !closed.contains(s),
              onTap: () => setState(() {
                if (!closed.remove(s)) closed.add(s);
              }),
            ),
            if (!closed.contains(s)) group(inStage(s).map(dragCard).toList()),
          ],
        if (inStage(stage).isEmpty) ...[
          const SizedBox(height: 90),
          const Icon(Icons.inbox_outlined, size: 60, color: green),
          const SizedBox(height: 16),
          Center(child: Text(q.isEmpty ? '暂无投递记录' : '没有匹配的岗位')),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => edit(), child: const Text('新增投递')),
          TextButton(onPressed: () => selectTab(1), child: const Text('去发现岗位')),
        ],
      ],
    );
  }

  Widget discovery() {
    final q = searches[1].text.trim().toLowerCase();
    final words = keywords
        .toLowerCase()
        .split(RegExp(r'[，、, ]+'))
        .where((e) => e.isNotEmpty);
    final list = jobs
        .where(
          (j) =>
              (!onlySaved || saved.contains(j)) &&
              (city == '城市' || city == j.$3) &&
              (kind == '类型' || kind == j.$4) &&
              (j.$1 + j.$2).toLowerCase().contains(q) &&
              (!recommended ||
                  words.isEmpty ||
                  words.any(j.$2.toLowerCase().contains)),
        )
        .toList();
    return ListView(
      key: const PageStorageKey('discover'),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 110),
      children: [
        heading(
          '发现岗位',
          subtitle: '示例岗位 · ${list.length} 个',
          action: pill('求职偏好', () async {
            final result = await input(
              context,
              '岗位关键词',
              keywords,
              '如 Flutter、Android，用逗号分隔',
            );
            if (mounted && result != null) {
              setState(() {
                keywords = result;
                ref.read(storage)?.setString('ui.keywords', keywords);
                recommended = true;
                onlySaved = false;
              });
            }
          }, icon: Icons.tune),
        ),
        search(1),
        strip([
          pill(
            '推荐',
            () => setState(() {
              recommended = true;
              onlySaved = false;
            }),
            selected: recommended && !onlySaved,
          ),
          pill(
            '全部',
            () => setState(() {
              recommended = false;
              onlySaved = false;
            }),
            selected: !recommended && !onlySaved,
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
          pill(
            '收藏',
            () => setState(() {
              onlySaved = true;
              recommended = false;
            }),
            selected: onlySaved,
          ),
        ]),
        section(
          onlySaved
              ? '我的收藏'
              : recommended
              ? '为你推荐'
              : '全部岗位',
        ),
        group([
          if (list.isEmpty) const ListTile(title: Text('没有匹配的岗位')),
          for (final j in list)
            ListTile(
              leading: Logo(j.$1),
              title: Text(
                j.$2,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('${j.$1} · ${j.$3} · ${j.$4}'),
              trailing: IconButton(
                tooltip: '收藏岗位',
                onPressed: () => setState(() {
                  if (!saved.remove(j)) saved.add(j);
                  ref
                      .read(storage)
                      ?.setStringList('ui.saved', saved.map(jobKey).toList());
                }),
                icon: Icon(
                  saved.contains(j) ? Icons.bookmark : Icons.bookmark_border,
                ),
              ),
              onTap: () async {
                final target = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(builder: (_) => JobPage(j)),
                );
                if (mounted && target != null) edit(job: j, target: target);
              },
            ),
        ]),
        if (!onlySaved && q.isEmpty) ...[
          section('招聘公告'),
          group([
            for (final title in ['腾讯 2027 届春招启动', '小米暑期实习开放申请'])
              ListTile(title: Text(title), subtitle: const Text('示例公告')),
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
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            for (final a in list)
                              ListTile(
                                leading: Logo(a.company),
                                title: Text(a.company),
                                subtitle: Text(a.role),
                                onTap: () => Navigator.pop(c, a),
                              ),
                          ],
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
        ],
      ),
      section('最近更新'),
      group([
        if (list.isEmpty) const ListTile(title: Text('暂无记录')),
        for (final a in list.take(3)) record(a, manage: true),
      ]),
      section('管理工具'),
      group([
        ListTile(
          leading: const Icon(Icons.layers_outlined),
          title: const Text('求职批次'),
          trailing: batchButton(),
        ),
        ListTile(
          leading: const Icon(Icons.view_kanban_outlined),
          title: const Text('看板与状态'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final s = await choose(context, '查看阶段', stages, stage);
            if (mounted && s != null) {
              setState(() {
                tab = 0;
                stage = s;
                closed.remove(s);
                searches.first.clear();
              });
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.archive_outlined),
          title: const Text('已归档投递'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ArchivePage()),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.bar_chart),
          title: const Text('求职统计'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => Stats(
                ref
                    .read(board)
                    .where((a) => batch == '全部批次' || a.batch == batch)
                    .toList(),
              ),
            ),
          ),
        ),
      ]),
      const Padding(
        padding: EdgeInsets.all(16),
        child: Text('预览版含示例记录 · 投递更改仅保存在本机', textAlign: TextAlign.center),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final list = ref
        .watch(board)
        .where((a) => !a.archived && (batch == '全部批次' || a.batch == batch))
        .toList();
    return Surface(
      Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: tab,
              children: [overview(list), discovery(), management(list)],
            ),
          ),
          if (MediaQuery.viewInsetsOf(context).bottom == 0)
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: dragging
                  ? Glass(
                      Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          for (final s in stages)
                            DragTarget<Application>(
                              onAcceptWithDetails: (d) =>
                                  edit(old: d.data, target: s),
                              builder: (c, items, _) => Container(
                                padding: const EdgeInsets.all(16),
                                color: items.isEmpty ? null : mint,
                                child: Text(s),
                              ),
                            ),
                        ],
                      ),
                      blur: true,
                    )
                  : Glass(
                      Row(
                        children: [
                          for (final (i, label) in ['进度', '发现', '管理'].indexed)
                            Expanded(
                              child: InkWell(
                                onTap: () => selectTab(i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        [
                                          CupertinoIcons.layers,
                                          CupertinoIcons.compass,
                                          CupertinoIcons.briefcase,
                                        ][i],
                                        size: 26,
                                        color: tab == i
                                            ? (dark(context) ? mint : green)
                                            : Colors.grey,
                                      ),
                                      Text(
                                        label,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: tab == i
                                              ? (dark(context) ? mint : green)
                                              : Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 30, child: VerticalDivider()),
                          Padding(
                            padding: const EdgeInsets.only(right: 9),
                            child: Glass(
                              IconButton(
                                tooltip: '新增投递',
                                icon: const Icon(Icons.add, size: 27),
                                onPressed: () => edit(),
                              ),
                              radius: 30,
                            ),
                          ),
                        ],
                      ),
                      radius: 40,
                      blur: true,
                    ),
            ),
        ],
      ),
    );
  }
}
