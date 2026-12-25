import 'dart:async';
import 'dart:math' show pi;

import 'package:confetti/confetti.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog.dart';
import '../countdown.dart';
import '../glass.dart';
import '../haptics.dart';
import '../model.dart';
import '../motion.dart';
import '../router.dart';
import '../settings.dart';
import '../update.dart';
import '../update_widgets.dart';
import 'applications_tab.dart';
import 'discovery_tab.dart';
import 'management_tab.dart';
import 'overview_tab.dart';

class Home extends ConsumerStatefulWidget {
  final AppTab? routeTab;
  final Widget? shellChild;
  const Home({super.key, this.routeTab, this.shellChild});
  @override
  ConsumerState<Home> createState() => _HomeState();
}

class _HomeState extends ConsumerState<Home> {
  late int tab = widget.routeTab?.index ?? 0;
  int prevTab = 0;
  late final PageController _pageController = PageController(initialPage: tab);
  bool _scrubbingNav = false;
  bool _animatingTab = false;
  String batch = batches.first,
      stage = '全部',
      city = '城市',
      kind = '类型',
      platform = '平台';
  String boardType = '全部类型';
  final searches = [TextEditingController(), TextEditingController()];
  final closed = <String>{};
  bool recommended = true;
  final saved = <Job>{};
  final dragging = ValueNotifier(false);
  late final ConfettiController confetti = ConfettiController(
    duration: const Duration(milliseconds: 1200),
  );
  Timer? confettiTimer;
  String? celebrationText;
  Timer? _updatePromptTimer;
  bool _showFloatingUpdate = false;

  List<String> get groups => groupNames(ref.read(settings));
  List<String> get active =>
      batchNames(ref.read(settings))
          .where((n) => !(ref.read(settings)['past'] ?? []).contains(n))
          .toList();

  String jobKey(Job j) => [j.$1, j.$2, j.$3, j.$4].join('|');

  void bookmark(Job j) {
    setState(() {
      if (!saved.remove(j)) saved.add(j);
    });
    ref.read(storage)?.setStringList('ui.saved', saved.map(jobKey).toList());
  }

  Widget favoriteButton(Job j) => StatefulBuilder(
    builder: (c, refresh) {
      final p = paletteOf(c);
      final isSaved = saved.contains(j);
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
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              key: ValueKey(isSaved),
              color: isSaved ? p.accent : p.textSecondary,
            ),
          ),
        ),
      );
    },
  );

  Future<void> showJob(Job j) async {
    final target = await context.pushJob(j, bookmark: favoriteButton(j));
    if (mounted && target != null) edit(job: j, target: target);
  }

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(storage);
    final opts = ref.read(settings);
    Haptics.enabled = opts['haptics'] != false;
    batch = opts['current'] ?? batches.first;
    final ids = prefs?.getStringList('ui.saved') ?? [];
    final allJobs = [...jobs, ...ref.read(catalog).jobs];
    saved.addAll(allJobs.where((j) => ids.contains(jobKey(j))));
  }

  @override
  void didUpdateWidget(covariant Home oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextTab = widget.routeTab?.index;
    if (nextTab != null && nextTab != tab) {
      prevTab = tab;
      tab = nextTab;
      if (!_scrubbingNav) {
        _scrollToTab(nextTab);
      }
    }
  }

  @override
  void dispose() {
    confettiTimer?.cancel();
    _updatePromptTimer?.cancel();
    _pageController.dispose();
    dragging.dispose();
    confetti.dispose();
    for (final s in searches) {
      s.dispose();
    }
    super.dispose();
  }

  Future<void> _scrollToTab(int i) async {
    if (!_pageController.hasClients) return;
    final current = _pageController.page ?? tab.toDouble();
    if ((current - i).abs() < 0.005) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _pageController.jumpToPage(i);
      return;
    }
    _animatingTab = true;
    try {
      await _pageController.animateToPage(
        i,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } finally {
      _animatingTab = false;
    }
  }

  void _onNavScrubStart() {
    _scrubbingNav = true;
  }

  void _onNavScrub(double pos) {
    if (!_pageController.hasClients) return;
    final position = _pageController.position;
    final viewport = position.viewportDimension;
    if (viewport <= 0) return;
    final targetOffset = (pos.clamp(0.0, AppTab.values.length - 1.0) * viewport)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    _pageController.jumpTo(targetOffset);
  }

  Future<void> _onNavScrubEnd(int target) async {
    _scrubbingNav = false;
    await _scrollToTab(target);
    if (!mounted) return;
    if (target != tab) {
      if (widget.routeTab != null) {
        context.goTab(AppTab.values[target]);
      } else {
        setState(() {
          prevTab = tab;
          tab = target;
        });
      }
    }
  }

  void selectTab(int i) {
    if (i == tab) return;
    Haptics.tap();
    _scrollToTab(i);
    if (widget.routeTab != null) {
      context.goTab(AppTab.values[i]);
      return;
    }
    setState(() {
      prevTab = tab;
      tab = i;
    });
  }

  Future<void> edit({
    Application? old,
    Job? job,
    String? target,
    String? presetCompany,
    String? presetLink,
  }) async {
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
    final result = await context.pushEdit(
      EditRouteArgs(
        old: old,
        job: job,
        target: target,
        presetCompany: presetCompany,
        presetLink: presetLink,
        batch: batch == '全部批次' ? active.first : batch,
      ),
    );
    if (!mounted || result == null) return;
    if (widget.routeTab != null) {
      context.goOverview();
    }
    setState(() {
      if (widget.routeTab == null) {
        prevTab = tab;
        tab = 0;
      }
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

  Widget batchButton() => pill(
    batch,
    () async {
      final b = await pickBatch(context, ref, batch, includeAll: true);
      if (mounted && b != null) {
        setState(() => batch = b);
        await ref.read(settings.notifier).put('current', b);
      }
    },
    icon: Icons.expand_more_rounded,
    dotColor: paletteOf(context).dopamineBlue,
  );

  Widget search(int i) {
    final p = paletteOf(context);
    return Glass(
      TextField(
        controller: searches[i],
        style: TextStyle(color: p.textPrimary, fontSize: 15),
        onChanged: (_) => setState(() {
          if (i == 0) {
            stage = '全部';
            closed.clear();
          }
        }),
        decoration: InputDecoration(
          hintText: i == 0 ? '搜索公司或岗位' : '搜索岗位、公司或方向',
          hintStyle: TextStyle(color: p.textTertiary),
          prefixIcon: Icon(Icons.search_rounded, color: p.textSecondary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          suffixIcon: searches[i].text.isEmpty
              ? (i == 0
                    ? IconButton(
                        tooltip: '筛选阶段',
                        icon: Icon(
                          Icons.tune_rounded,
                          color: stage != '全部' ? p.accent : p.textSecondary,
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
                  icon: Icon(Icons.clear, color: p.textSecondary),
                  onPressed: () {
                    Haptics.tick();
                    setState(searches[i].clear);
                  },
                ),
        ),
      ),
      radius: 18,
    );
  }

  Future<void> openTimeline(Application a) async {
    final result = await context.pushTimeline(a);
    if (!mounted || result == null) return;
    switch (result) {
      case TimelineEdit(:final application):
        edit(old: application);
      case TimelineArchived(:final application):
        notice(
          context,
          '已归档「${application.company}」',
          actionLabel: '撤销',
          onAction: () {
            final current = ref
                .read(board)
                .where((e) => e == application)
                .firstOrNull;
            if (current != null) {
              ref.read(board.notifier).save(current.toggleArchive(), current);
            }
          },
        );
      case TimelineTrashed(:final application):
        notice(
          context,
          '已移入回收站，30 天内可恢复',
          actionLabel: '撤销',
          onAction: () {
            final current = ref
                .read(board)
                .where((e) => e == application)
                .firstOrNull;
            if (current != null) {
              ref.read(board.notifier).save(current.recycle(), current);
            }
          },
        );
    }
  }

  Widget _buildCelebrationOverlay(AppPalette p) => Stack(
    children: [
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
            colors: [
              p.dopamineRose,
              p.dopamineBlue,
              p.dopamineSage,
              p.dopamineButter,
              p.dopamineLavender,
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
                            Icon(
                              Icons.workspace_premium_rounded,
                              color: p.stageOffer,
                              size: 20,
                            ),
                            Flexible(
                              child: Text(
                                celebrationText!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: p.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      color: p.stageOfferSoft.withValues(alpha: 0.96),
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
  );

  void _triggerFloatingUpdatePrompt() {
    _updatePromptTimer?.cancel();
    setState(() => _showFloatingUpdate = true);
    ref.read(appUpdateProvider.notifier).markFloatingPromptShown();
    _updatePromptTimer = Timer(const Duration(seconds: 6), () {
      if (!mounted) return;
      setState(() => _showFloatingUpdate = false);
    });
  }

  void _dismissFloatingUpdatePrompt() {
    _updatePromptTimer?.cancel();
    if (_showFloatingUpdate) {
      setState(() => _showFloatingUpdate = false);
    }
  }

  Widget _buildBottomBar(AppPalette p, {required bool hasUpdate}) => ValueListenableBuilder<bool>(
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
              Padding(
                padding: const EdgeInsets.all(6),
                child: Wrap(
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
                          final cStage = stageColorOf(p, s);
                          return AnimatedScale(
                            scale: hovering ? 1.08 : 1.0,
                            duration: const Duration(milliseconds: 160),
                            curve: Curves.easeOutBack,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: hovering
                                    ? cStage.withValues(alpha: 0.16)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                s,
                                style: TextStyle(
                                  fontWeight: hovering
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: hovering ? cStage : p.textPrimary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
              blur: true,
            )
          : LiquidTabBar(
              key: const ValueKey('nav-bar'),
              index: tab,
              onChanged: selectTab,
              pageController: _pageController,
              onScrubStart: _onNavScrubStart,
              onScrub: _onNavScrub,
              onScrubEnd: _onNavScrubEnd,
              accent: p.accentSoft,
              ink: p.accentInk,
              activeTint: p.accent,
              items: [
                const LiquidTabItem(
                  label: '概览',
                  icon: Icons.layers_outlined,
                  activeIcon: Icons.layers_rounded,
                ),
                const LiquidTabItem(
                  label: '申请',
                  icon: Icons.description_outlined,
                  activeIcon: Icons.description_rounded,
                ),
                const LiquidTabItem(
                  label: '发现',
                  icon: Icons.explore_outlined,
                  activeIcon: Icons.explore_rounded,
                ),
                LiquidTabItem(
                  label: '我的',
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  badge: hasUpdate,
                ),
              ],
            ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    ref.listen<CatalogState>(catalog, (prev, next) {
      if (next.items.isEmpty) return;
      final ids = ref.read(storage)?.getStringList('ui.saved') ?? const [];
      if (ids.isEmpty) return;
      final matched = next.jobs.where((j) => ids.contains(jobKey(j)));
      if (matched.any((j) => !saved.contains(j))) {
        setState(() => saved.addAll(matched));
      }
    });
    ref.listen<bool>(
      settings.select((s) => s['haptics'] != false),
      (_, enabled) => Haptics.enabled = enabled,
    );
    ref.listen<bool>(
      appUpdateProvider.select((u) => u.shouldShowFloatingPrompt),
      (prev, shouldShow) {
        if (shouldShow && prev != true && celebrationText == null) {
          _triggerFloatingUpdatePrompt();
        }
      },
    );
    final hasUpdate = ref.watch(appUpdateProvider.select((u) => u.hasUpdate));
    ref.watch(settings.select((s) => (s['groups'], s['batches'], s['past'])));
    final p = paletteOf(context);
    final list = ref
        .watch(board)
        .where(
          (a) =>
              a.visible &&
              !a.archived &&
              (batch == '全部批次' || a.batch == batch),
        )
        .toList();
    final showQuickAdd =
        tab == 1 && MediaQuery.viewInsetsOf(context).bottom == 0;

    return Surface(
      Stack(
        fit: StackFit.expand,
        children: [
          if (widget.shellChild != null)
            Positioned.fill(child: Offstage(child: widget.shellChild!)),
          Positioned.fill(
            child: PageView(
              controller: _pageController,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (i) {
                if (_scrubbingNav || _animatingTab) return;
                if (i != tab) {
                  Haptics.tick();
                  if (widget.routeTab != null) {
                    context.goTab(AppTab.values[i]);
                  } else {
                    setState(() {
                      prevTab = tab;
                      tab = i;
                    });
                  }
                }
              },
              children: [
                OverviewTab(
                  all: list,
                  batchButton: batchButton(),
                  onSelectTab: selectTab,
                  onEdit: edit,
                  onOpenTimeline: openTimeline,
                ),
                ApplicationsTab(
                  all: list,
                  searchQuery: searches.first.text,
                  stage: stage,
                  boardType: boardType,
                  closed: closed,
                  groups: groups,
                  dragging: dragging,
                  batchButton: batchButton(),
                  searchField: search(0),
                  onStageChanged: (s) => setState(() {
                    stage = s;
                    closed.remove(s);
                  }),
                  onBoardTypeChanged: (t) => setState(() => boardType = t),
                  onToggleClosed: (s) => setState(() {
                    if (!closed.remove(s)) closed.add(s);
                  }),
                  onEdit: edit,
                  onOpenTimeline: openTimeline,
                  onSelectTab: selectTab,
                ),
                DiscoveryTab(
                  searchQuery: searches[1].text,
                  recommended: recommended,
                  city: city,
                  kind: kind,
                  platform: platform,
                  saved: saved,
                  searchField: search(1),
                  onRecommendedChanged: (v) => setState(() => recommended = v),
                  onCityChanged: (c) => setState(() => city = c),
                  onKindChanged: (k) => setState(() => kind = k),
                  onPlatformChanged: (p) => setState(() => platform = p),
                  onBookmark: bookmark,
                  favoriteButton: favoriteButton,
                  onShowJob: showJob,
                  onEdit: edit,
                ),
                ManagementTab(
                  list: list,
                  batch: batch,
                  groups: groups,
                  activeBatches: active,
                  batchButton: batchButton(),
                  onEdit: edit,
                  onOpenTimeline: openTimeline,
                  onBatchChanged: (next) {
                    setState(() => batch = next);
                    ref.read(settings.notifier).put('current', next);
                  },
                  onShowWelcome: () => context.goWelcome(),
                ),
              ],
            ),
          ),
          if (celebrationText != null) _buildCelebrationOverlay(p),
          if (celebrationText == null && _showFloatingUpdate)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: UpdateFloatingPrompt(
                onDismiss: _dismissFloatingUpdatePrompt,
              ),
            ),
          if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 84,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.6, 1.0],
                      colors: [
                        p.bg.withValues(alpha: 0),
                        p.bg.withValues(alpha: 0.24),
                        p.bg.withValues(alpha: 0.68),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (showQuickAdd)
              Positioned.fill(
                child: LuxurySpeedDialFab(
                  hiddenListenable: dragging,
                  actions: [
                    SpeedDialAction(
                      label: '新增投递',
                      subtitle: '记录公司、岗位与进度',
                      icon: Icons.add_task_rounded,
                      color: p.dopamineBlue,
                      onTap: () => edit(),
                    ),
                    SpeedDialAction(
                      label: '新增面试',
                      subtitle: '预约面试时间与轮次',
                      icon: Icons.event_available_rounded,
                      color: p.dopamineLavender,
                      onTap: () => edit(target: '面试中'),
                    ),
                    SpeedDialAction(
                      label: '自定义倒计时',
                      subtitle: '创建专属面试或网申提醒',
                      icon: Icons.timer_outlined,
                      color: p.dopamineRose,
                      onTap: () => showCountdownEditor(context, ref),
                    ),
                  ],
                ),
              ),
            Positioned(
              bottom: 14,
              left: 12,
              right: 12,
              child: _buildBottomBar(p, hasUpdate: hasUpdate),
            ),
          ],
        ],
      ),
    );
  }
}
