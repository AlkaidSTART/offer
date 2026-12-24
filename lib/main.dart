import 'dart:async';
import 'dart:math' show pi;

import 'package:animations/animations.dart';
import 'package:confetti/confetti.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'countdown.dart';
import 'details.dart';
import 'discovery.dart';
import 'glass.dart';
import 'haptics.dart';
import 'model.dart';
import 'motion.dart';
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

class MyApp extends ConsumerWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = AppThemeMode.fromKey(ref.watch(settings)['theme'] as String?);
    final p = AppPalette.resolve(mode);
    const brightness = Brightness.light;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: p.accent,
          brightness: brightness,
          surface: p.elevated,
        ).copyWith(
          primary: p.accent,
          onPrimary: p.primaryFg,
          secondary: p.accentInk,
          surface: p.elevated,
          onSurface: p.textPrimary,
          onSurfaceVariant: p.textSecondary,
          outline: p.border,
          outlineVariant: p.divider,
          error: p.danger,
        );
    final themeData = ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      fontFamilyFallback: const ['PingFang SC', 'Noto Sans CJK SC'],
      extensions: [p],
      dividerColor: p.divider,
      dialogTheme: DialogThemeData(
        backgroundColor: p.elevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: p.textPrimary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.elevated,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.textTertiary.withValues(alpha: 0.45),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        textColor: p.textPrimary,
        iconColor: p.textSecondary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(color: p.textTertiary),
        labelStyle: TextStyle(color: p.textSecondary),
        prefixIconColor: p.textSecondary,
        suffixIconColor: p.textSecondary,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.pillBg,
        selectedColor: p.pillSelectedBg,
        labelStyle: TextStyle(color: p.pillFg),
        secondaryLabelStyle: TextStyle(color: p.pillSelectedFg),
        side: BorderSide(color: p.pillBorder, width: 0.8),
        shape: const StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xff0f172a),
        contentTextStyle: const TextStyle(color: Color(0xffffffff)),
        actionTextColor: const Color(0xff93c5fd),
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 84),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: p.accent),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          side: BorderSide(color: p.border, width: 1),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primaryBg,
          foregroundColor: p.primaryFg,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.primaryFg : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.primaryBg : p.track,
        ),
      ),
    );
    return MaterialApp.router(
      routerConfig: router,
      title: 'Offer',
      debugShowCheckedModeBanner: false,
      theme: themeData,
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
  String boardType = '全部类型';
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
    final result = await Navigator.push<Application>(
      context,
      sharedAxisRoute<Application>(
        EditPage(
          old: old,
          job: job,
          target: target,
          presetCompany: presetCompany,
          presetLink: presetLink,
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
      radius: 14,
    );
  }

  Widget strip(List<Widget> children) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(spacing: 8, children: children),
    ),
  );

  Future<void> openTimeline(Application a) async {
    final result = await Navigator.push<(String, Application)>(
      context,
      sharedAxisRoute<(String, Application)>(Timeline(a)),
    );
    if (!mounted || result == null) return;
    final (action, target) = result;
    if (action == 'edit') {
      edit(old: target);
    } else if (action == 'archived') {
      notice(
        context,
        '已归档「${target.company}」',
        actionLabel: '撤销',
        onAction: () {
          final current = ref.read(board).where((e) => e == target).firstOrNull;
          if (current != null) {
            ref.read(board.notifier).save(current.toggleArchive(), current);
          }
        },
      );
    } else if (action == 'trashed') {
      notice(
        context,
        '已移入回收站，30 天内可恢复',
        actionLabel: '撤销',
        onAction: () {
          final current = ref.read(board).where((e) => e == target).firstOrNull;
          if (current != null) {
            ref.read(board.notifier).save(current.recycle(), current);
          }
        },
      );
    }
  }

  Widget record(Application a, {bool manage = false}) {
    final p = paletteOf(context);
    final rawColorIndex = int.tryParse(a.events.first['color'] ?? '');
    final badgeColor = rawColorIndex != null
        ? statusColorFromIndex(p, rawColorIndex, a.stage)
        : stageColorOf(p, a.stage);
    final wait = a.waitingDays;
    final staleWait = wait != null && wait >= 7;
    final timeLabel = a.isUpcomingInterview && a.scheduledAt != null
        ? formatRelativeTime(a.scheduledAt!)
        : (staleWait ? '等待 $wait 天' : a.time);
    final meta = [a.role, a.city].where((s) => s.isNotEmpty).join(' · ');

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
      leading: Logo(a.company),
      title: Row(
        children: [
          Flexible(
            child: Text(
              a.company,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
          ),
          if (!manage && a.jobType.isNotEmpty) ...[
            const SizedBox(width: 6),
            MiniTag(a.jobType),
          ],
        ],
      ),
      subtitle: meta.isEmpty
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: p.textSecondary),
              ),
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth:
                  MediaQuery.sizeOf(context).width * (manage ? 0.30 : 0.28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusBadge(a.status, color: badgeColor),
                if (!manage)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      timeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: (staleWait || a.isUpcomingInterview)
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: a.isUpcomingInterview
                            ? p.stageInterview
                            : (staleWait ? p.warning : p.textTertiary),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (!manage) ...[
            const SizedBox(width: 2),
            IconButton(
              tooltip: '编辑',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              padding: EdgeInsets.zero,
              icon: Icon(Icons.edit_outlined, size: 17, color: p.textTertiary),
              onPressed: () {
                Haptics.tick();
                edit(old: a);
              },
            ),
          ],
        ],
      ),
      onTap: () {
        Haptics.tick();
        if (manage) {
          edit(old: a);
          return;
        }
        openTimeline(a);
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  Logo(a.company, size: 36),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.company,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: paletteOf(context).textPrimary,
                        ),
                      ),
                      if (a.role.isNotEmpty)
                        Text(
                          a.role,
                          style: TextStyle(
                            fontSize: 12,
                            color: paletteOf(context).textSecondary,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            blur: true,
          ).animate().scale(
            begin: const Offset(0.95, 0.95),
            end: const Offset(1.03, 1.03),
            duration: 180.ms,
            curve: Curves.easeOutBack,
          ),
    ),
    childWhenDragging: Opacity(opacity: 0.35, child: record(a)),
    child: record(a),
  );

  Widget? focusBanner(List<Application> all) {
    final p = paletteOf(context);
    final upcoming = collectUpcomingCountdowns(all, ref.watch(countdowns));
    if (upcoming.isNotEmpty) {
      final next = upcoming.first;
      final accent = Color(next.colorValue);
      final ink = legibleInkOf(accent);
      final rel = formatRelativeTime(next.targetAt);
      final remain = formatCountdownCompact(next.targetAt);
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: PressScale(
          scale: 0.985,
          haptic: true,
          child: Glass(
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                if (next.application != null) {
                  openTimeline(next.application!);
                } else if (next.custom != null) {
                  showCountdownEditor(context, ref, existing: next.custom);
                }
              },
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: 4, color: accent),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.24),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                next.isCustom
                                    ? Icons.timer_outlined
                                    : Icons.event_available_rounded,
                                color: ink,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '下一场安排 · $rel',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: ink,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    next.subtitle.isEmpty
                                        ? next.title
                                        : '${next.subtitle} · ${next.title}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            StatusBadge(remain, color: accent),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            radius: 16,
            borderColor: accent.withValues(alpha: 0.42),
            glowColor: accent,
          ),
        ),
      );
    }

    final stale = all.where((a) => (a.waitingDays ?? 0) >= 7).toList();
    if (stale.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: PressScale(
          scale: 0.98,
          haptic: true,
          child: Glass(
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => openTimeline(stale.first),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded, color: p.warning, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${stale.length} 条投递已等待 ≥ 7 天，点此跟进',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.warning,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: p.warning,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
            color: p.warningSoft,
            radius: 18,
          ),
        ),
      );
    }
    return null;
  }

  Widget overview(List<Application> all) {
    final p = paletteOf(context);
    final delivered = all.where((a) => a.stage != '待投递').length;
    final interviews = all.where((a) => a.stage.startsWith('面试')).length;
    final offers = all.where((a) => a.stage == 'Offer').length;
    final upcoming = collectUpcomingCountdowns(all, ref.watch(countdowns));

    Widget metric(int value, String label, Color accent, Color ink) => Expanded(
      child: PressScale(
        scale: 0.96,
        haptic: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => selectTab(1),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 13, 12, 13),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: 0.24),
                  accent.withValues(alpha: 0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: accent.withValues(alpha: 0.42),
                width: 0.9,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 8),
                AnimatedNumber(
                  value,
                  style: TextStyle(
                    fontSize: 28,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.9,
                    color: p.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Widget quickActionTile({
      required IconData icon,
      required String title,
      required String subtitle,
      required Color accent,
      required VoidCallback onTap,
    }) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.24),
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: legibleInkOf(accent), size: 19),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: p.textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: p.textSecondary, fontSize: 12),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: p.textTertiary),
      onTap: () {
        Haptics.tick();
        onTap();
      },
    );

    return ListView(
      key: const PageStorageKey('dashboard'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        heading('概览', action: batchButton()),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Row(
            spacing: 10,
            children: [
              metric(delivered, '已投递', p.dopamineBlue, p.dopamineBlueInk),
              metric(
                interviews,
                '面试中',
                p.dopamineLavender,
                p.dopamineLavenderInk,
              ),
              metric(offers, 'Offer', p.dopamineSage, p.dopamineSageInk),
            ],
          ),
        ).enter(index: 0),
        section(
          '面试倒计时',
          dotColor: p.dopamineLavender,
          trailing: pill(
            '自定义',
            () => showCountdownEditor(context, ref),
            icon: Icons.add_rounded,
            dotColor: p.dopamineRose,
          ),
        ),
        if (upcoming.isNotEmpty) ...[
          LiveCountdownCard(
            item: upcoming.first,
            onTap: () {
              final first = upcoming.first;
              if (first.application != null) {
                openTimeline(first.application!);
              } else if (first.custom != null) {
                showCountdownEditor(context, ref, existing: first.custom);
              }
            },
            onEdit: upcoming.first.custom != null
                ? () => showCountdownEditor(
                    context,
                    ref,
                    existing: upcoming.first.custom,
                  )
                : null,
          ).enter(index: 1),
          if (upcoming.length > 1) ...[
            const SizedBox(height: 10),
            group([
              for (final item in upcoming.skip(1).take(3))
                CountdownCompactTile(
                  item: item,
                  onTap: () {
                    if (item.application != null) {
                      openTimeline(item.application!);
                    } else if (item.custom != null) {
                      showCountdownEditor(context, ref, existing: item.custom);
                    }
                  },
                ),
            ]).enter(index: 2),
          ],
        ] else
          Glass(
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.dopamineLavender.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.timer_outlined,
                      color: p.dopamineLavenderInk,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '暂无进行中的倒计时',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '预约面试或创建自定义提醒，实时倒数不遗漏',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  pill(
                    '新建',
                    () => showCountdownEditor(context, ref),
                    selected: true,
                    dotColor: p.dopamineRose,
                  ),
                ],
              ),
            ),
            radius: 18,
          ).enter(index: 1),
        section('接下来', dotColor: p.dopamineButter),
        group([
          quickActionTile(
            icon: Icons.edit_note_rounded,
            title: '记录一次投递',
            subtitle: '快速归档新公司与岗位进度',
            accent: p.dopamineBlue,
            onTap: edit,
          ),
          quickActionTile(
            icon: Icons.event_available_rounded,
            title: '新增面试安排',
            subtitle: '直接设定面试轮次与倒计时',
            accent: p.dopamineLavender,
            onTap: () => edit(target: '面试中'),
          ),
          quickActionTile(
            icon: Icons.list_alt_rounded,
            title: '查看所有申请',
            subtitle: '按阶段浏览、搜索与拖拽推进',
            accent: p.dopamineSage,
            onTap: () => selectTab(1),
          ),
        ]).enter(index: 2),
        section(
          '最近申请',
          dotColor: p.dopamineRose,
          trailing: TextButton(
            onPressed: () => selectTab(1),
            child: Text('全部', style: TextStyle(color: p.textSecondary)),
          ),
        ),
        if (all.isEmpty)
          Glass(
            Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                '添加第一条申请，开始整理求职进度。',
                style: TextStyle(color: p.textSecondary),
              ),
            ),
          )
        else
          group(all.take(3).map((a) => record(a)).toList()).enter(index: 3),
      ],
    );
  }

  Widget applications(List<Application> all) {
    final p = paletteOf(context);
    final q = searches.first.text.toLowerCase().trim();
    final byStage = <String, List<Application>>{};
    final companies = <String>{};
    var total = 0;
    for (final a in all) {
      if (boardType != '全部类型' && a.jobType != boardType) continue;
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
          ? <String>['面试中', '笔试', 'Offer', '已投递', '待投递', '已结束']
          : groups),
    ];
    final availableTypes = all
        .map((a) => a.jobType)
        .where((t) => t.isNotEmpty)
        .toSet();
    final focus = q.isEmpty && stage == '全部' ? focusBanner(all) : null;

    return CustomScrollView(
      key: const PageStorageKey('board'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 128),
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
                  ?focus,
                  strip([
                    for (final s in order)
                      if (s == '全部' || count(s) > 0 || s == stage)
                        pill(
                          '$s ${count(s)}',
                          () => setState(() {
                            stage = s;
                            closed.remove(s);
                          }),
                          selected: s == stage,
                          dotColor: s == '全部' ? null : stageColorOf(p, s),
                        ),
                    if (availableTypes.length > 1 || boardType != '全部类型')
                      pill(
                        boardType,
                        () async {
                          final picked = await choose(context, '按招聘类型筛选', [
                            '全部类型',
                            '校招',
                            '实习',
                            '社招',
                          ], boardType);
                          if (mounted && picked != null) {
                            setState(() => boardType = picked);
                          }
                        },
                        selected: boardType != '全部类型',
                        icon: Icons.expand_more_rounded,
                      ),
                  ]),
                ],
              ),
              for (final s in order.skip(1))
                if ((stage == '全部' || stage == s) && count(s) > 0) ...[
                  SliverToBoxAdapter(
                    child: section(
                      '$s ${count(s)}',
                      dotColor: stageColorOf(p, s),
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
                    heroArt(
                      q.isEmpty
                          ? Icons.rocket_launch_outlined
                          : Icons.search_off_rounded,
                    ),
                    Center(
                      child: Text(
                        q.isEmpty ? '还没有投递记录' : '没有匹配的岗位',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: Text(
                        q.isEmpty ? '记下第一条投递，轻松跟进每一轮面试' : '试试清空搜索词或切换求职批次',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      icon: const Icon(Icons.add_rounded, size: 20),
                      onPressed: () {
                        Haptics.tap();
                        edit();
                      },
                      label: const Text('新增投递'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.event_available_outlined, size: 19),
                      onPressed: () {
                        Haptics.tap();
                        edit(target: '面试中');
                      },
                      label: const Text('新增面试安排'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.explore_outlined, size: 19),
                      onPressed: () {
                        Haptics.tick();
                        selectTab(2);
                      },
                      label: const Text('去发现岗位'),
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
                    color: paletteOf(context).divider,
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
    final p = paletteOf(context);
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
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 118),
      children: [
        heading(
          '发现岗位',
          subtitle: list.isEmpty ? '暂无岗位' : '${list.length} 个岗位',
          action: pill('求职偏好', () async {
            final done = await pushPage<bool>(context, const PreferencesPage());
            if (mounted && done == true) setState(() => recommended = true);
          }, icon: Icons.tune_rounded),
        ),
        search(1),
        strip([
          pill(
            '推荐',
            () => setState(() => recommended = true),
            selected: recommended,
          ),
          pill(
            '全部',
            () => setState(() => recommended = false),
            selected: !recommended,
          ),
          pill(city, () async {
            final s = await choose(context, '城市', [
              '城市',
              ...jobs.map((j) => j.$3).toSet(),
            ], city);
            if (mounted && s != null) setState(() => city = s);
          }, icon: Icons.expand_more_rounded),
          pill(kind, () async {
            final s = await choose(context, '招聘类型', [
              '类型',
              '校招',
              '社招',
              '实习',
            ], kind);
            if (mounted && s != null) setState(() => kind = s);
          }, icon: Icons.expand_more_rounded),
          pill(saved.isEmpty ? '收藏' : '收藏 ${saved.length}', () async {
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
                        () => edit(),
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
                onTap: () => showJob(j),
              ),
          ]),
        if (q.isEmpty) ...[
          section(
            '官方招聘直达',
            dotColor: p.stageApplied,
            trailing: MiniTag('官网为准'),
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
                      () => edit(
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

  Widget management(List<Application> list) {
    final p = paletteOf(context);
    final allRows = ref.watch(board);
    final archivedCount = allRows.where((a) => a.visible && a.archived).length;
    final trashCount = allRows
        .where((a) => !a.visible && a.remaining > 0)
        .length;
    final interviewCount = list.where((a) => a.stage == '面试中').length;
    final offerCount = list.where((a) => a.stage == 'Offer').length;
    final appliedCount = list.where((a) => a.stage != '待投递').length;
    final currentTheme = AppThemeMode.fromKey(
      ref.watch(settings)['theme'] as String?,
    );

    Widget quickStat(String label, int val, {Color? valueColor}) => Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Haptics.tick();
          pushPage(context, Stats(batch));
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              AnimatedNumber(
                val,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: valueColor ?? p.textPrimary,
                  height: 1.1,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: p.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return ListView(
      key: const PageStorageKey('manage'),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 118),
      children: [
        heading('我的', subtitle: '求职配置与数据管理', action: batchButton()),
        Glass(
          IntrinsicHeight(
            child: Row(
              children: [
                quickStat(
                  '已投递',
                  appliedCount,
                  valueColor: appliedCount > 0 ? p.dopamineBlueInk : null,
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 0.8,
                  indent: 14,
                  endIndent: 14,
                  color: p.divider,
                ),
                quickStat(
                  '面试中',
                  interviewCount,
                  valueColor: interviewCount > 0 ? p.dopamineLavenderInk : null,
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 0.8,
                  indent: 14,
                  endIndent: 14,
                  color: p.divider,
                ),
                quickStat(
                  'Offer',
                  offerCount,
                  valueColor: offerCount > 0 ? p.dopamineSageInk : null,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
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
                      borderRadius: BorderRadius.circular(20),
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
                                  title: Text(
                                    a.company,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(a.role),
                                  trailing: StatusBadge(
                                    a.status,
                                    color: stageColorOf(p, a.stage),
                                  ),
                                  onTap: () => Navigator.pop(c, a),
                                );
                              },
                            ),
                          ),
                        );
                        if (a != null && mounted) edit(old: a);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 8,
                          children: [
                            Icon(
                              add
                                  ? Icons.add_circle_rounded
                                  : Icons.update_rounded,
                              color: add ? p.primaryFg : p.accent,
                              size: 23,
                            ),
                            Text(
                              add ? '新增投递' : '更新进度',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: add ? p.primaryFg : p.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    color: add ? p.primaryBg : null,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        PressScale(
          scale: 0.98,
          haptic: true,
          child: Glass(
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                Haptics.tap();
                edit(target: '面试中');
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.event_available_rounded, color: p.accent, size: 21),
                    const SizedBox(width: 8),
                    Text('新增面试安排', style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        ),
        section('最近更新', dotColor: p.stageInterview),
        group([
          if (list.isEmpty)
            ListTile(
              title: Text('暂无记录', style: TextStyle(color: p.textSecondary)),
            ),
          for (final a in list.take(3)) record(a, manage: true),
        ]),
        section('求职配置', dotColor: p.dopamineBlue),
        group([
          setting(
            Icons.layers_outlined,
            '求职批次',
            batch,
            () async {
              final chosen = await pushPage<String>(
                context,
                BatchesPage(batch),
              );
              if (!mounted) return;
              final next =
                  chosen ??
                  (active.contains(batch) || batch == '全部批次'
                      ? batch
                      : active.first);
              setState(() => batch = next);
              ref.read(settings.notifier).put('current', next);
            },
            iconColor: p.dopamineBlue,
          ),
          setting(
            Icons.view_kanban_outlined,
            '看板与状态',
            '${groups.length} 列',
            () => pushPage(context, const BoardSettings()),
            iconColor: p.dopamineLavender,
          ),
        ]),
        section('数据与回顾', dotColor: p.dopamineSage),
        group([
          setting(
            Icons.bar_chart_rounded,
            '求职统计',
            '',
            () => pushPage(context, Stats(batch)),
            iconColor: p.dopamineSage,
          ),
          setting(
            Icons.swap_vert_rounded,
            '数据导入与导出',
            'JSON / CSV',
            () => pushPage(context, const TransferPage()),
            iconColor: p.dopamineBlue,
          ),
          setting(
            Icons.archive_outlined,
            '已归档投递',
            archivedCount > 0 ? '$archivedCount' : '',
            () => pushPage(context, const ArchivePage()),
            iconColor: p.dopamineButter,
          ),
          setting(
            Icons.delete_outline_rounded,
            '回收站',
            trashCount > 0 ? '$trashCount' : '',
            () => pushPage(context, const ArchivePage(trash: true)),
            iconColor: p.dopamineRose,
          ),
        ]),
        section('偏好与帮助', dotColor: p.dopamineButter),
        group([
          setting(
            Icons.palette_outlined,
            '外观主题',
            currentTheme.label,
            () async {
              final chosen = await pickThemeMode(context, currentTheme);
              if (chosen != null && mounted) {
                Haptics.success();
                ref.read(settings.notifier).put('theme', chosen.key);
              }
            },
            iconColor: p.dopamineRose,
          ),
          SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 2,
            ),
            secondary: Icon(
              Icons.vibration_rounded,
              color: p.textSecondary,
              size: 20,
            ),
            title: Text(
              '触觉震动',
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 15,
                color: p.textPrimary,
              ),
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
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Center(
            child: Text(
              '本地存储 · 无需注册 · 无广告',
              style: TextStyle(
                fontSize: 12,
                color: p.textTertiary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final opts = ref.watch(settings);
    final p = paletteOf(context);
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
    final list = tab == 2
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
    final showQuickAdd =
        tab == 1 && MediaQuery.viewInsetsOf(context).bottom == 0;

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
                  1 => applications(list),
                  2 => discovery(),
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
          if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 98,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        p.bg.withValues(alpha: 0),
                        p.bg.withValues(alpha: 0.92),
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
                                        duration: const Duration(
                                          milliseconds: 160,
                                        ),
                                        curve: Curves.easeOutBack,
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 160,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: hovering
                                                ? cStage.withValues(alpha: 0.16)
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          child: Text(
                                            s,
                                            style: TextStyle(
                                              fontWeight: hovering
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: hovering
                                                  ? cStage
                                                  : p.textPrimary,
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
                          accent: p.accentSoft,
                          ink: p.accentInk,
                          activeTint: p.accent,
                          items: const [
                            LiquidTabItem(
                              label: '概览',
                              icon: CupertinoIcons.layers,
                              activeIcon: CupertinoIcons.layers_fill,
                            ),
                            LiquidTabItem(
                              label: '申请',
                              icon: CupertinoIcons.doc_text,
                              activeIcon: CupertinoIcons.doc_text_fill,
                            ),
                            LiquidTabItem(
                              label: '发现',
                              icon: CupertinoIcons.compass,
                              activeIcon: CupertinoIcons.compass_fill,
                            ),
                            LiquidTabItem(
                              label: '我的',
                              icon: CupertinoIcons.person,
                              activeIcon: CupertinoIcons.person_fill,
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
