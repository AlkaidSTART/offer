import 'package:animations/animations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'discovery.dart';
import 'home/home_page.dart';
import 'model.dart';
import 'pages/archive_page.dart';
import 'pages/basic_info_edit_page.dart';
import 'pages/edit_page.dart';
import 'pages/stats_page.dart';
import 'pages/timeline_page.dart';
import 'settings.dart';
import 'transfer.dart';
import 'welcome.dart';

/// Top-level route paths for the entire app.
abstract final class AppRoutes {
  static const root = '/';
  static const welcome = '/welcome';

  // Main shell tabs
  static const overview = '/overview';
  static const applications = '/applications';
  static const discovery = '/discovery';
  static const me = '/me';

  // Applications secondary pages
  static const edit = '/applications/edit';
  static const timeline = '/applications/timeline';
  static const snapshot = '/applications/snapshot';
  static const basicInfo = '/applications/basic-info';

  // Discovery secondary pages
  static const job = '/discovery/job';
  static const favorites = '/discovery/favorites';
  static const news = '/discovery/news';
  static const preferences = '/discovery/preferences';

  // Management / settings secondary pages
  static const batches = '/me/batches';
  static const boardSettings = '/me/board-settings';
  static const statusEditor = '/me/board-settings/status';
  static const stats = '/me/stats';
  static const transfer = '/me/transfer';
  static const importPreview = '/me/transfer/import';
  static const archive = '/me/archive';
}

/// Bottom navigation tabs mapped to their route paths.
enum AppTab {
  overview(AppRoutes.overview),
  applications(AppRoutes.applications),
  discovery(AppRoutes.discovery),
  me(AppRoutes.me);

  final String path;
  const AppTab(this.path);

  static AppTab fromPath(String path) => switch (path) {
    AppRoutes.applications => AppTab.applications,
    AppRoutes.discovery => AppTab.discovery,
    AppRoutes.me => AppTab.me,
    _ => AppTab.overview,
  };
}

/// Typed arguments for [EditPage].
class EditRouteArgs {
  final Application? old;
  final Job? job;
  final String? target;
  final String? presetCompany;
  final String? presetLink;
  final String batch;

  const EditRouteArgs({
    this.old,
    this.job,
    this.target,
    this.presetCompany,
    this.presetLink,
    required this.batch,
  });
}

/// Typed arguments for [JobPage].
class JobRouteArgs {
  final Job job;
  final Widget? bookmark;
  const JobRouteArgs(this.job, {this.bookmark});
}

/// Typed arguments for [Favorites].
class FavoritesRouteArgs {
  final Set<Job> saved;
  final void Function(Job) toggle;
  const FavoritesRouteArgs(this.saved, this.toggle);
}

/// Typed arguments for [StatusEditor].
class StatusEditorRouteArgs {
  final String group;
  final int? index;
  const StatusEditorRouteArgs(this.group, {this.index});
}

/// Typed arguments for [ImportPage].
class ImportRouteArgs {
  final String fileName;
  final ImportPlan plan;
  const ImportRouteArgs(this.fileName, this.plan);
}

/// Typed result returned from [Timeline].
sealed class TimelineResult {
  final Application application;
  const TimelineResult(this.application);
}

final class TimelineEdit extends TimelineResult {
  const TimelineEdit(super.application);
}

final class TimelineArchived extends TimelineResult {
  const TimelineArchived(super.application);
}

final class TimelineTrashed extends TimelineResult {
  const TimelineTrashed(super.application);
}

CustomTransitionPage<T> _axisPage<T>(
  GoRouterState state,
  Widget child, {
  SharedAxisTransitionType type = SharedAxisTransitionType.horizontal,
}) => CustomTransitionPage<T>(
  key: state.pageKey,
  child: child,
  transitionDuration: const Duration(milliseconds: 300),
  reverseTransitionDuration: const Duration(milliseconds: 240),
  transitionsBuilder: (context, animation, secondaryAnimation, child) =>
      SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        transitionType: type,
        fillColor: Colors.transparent,
        child: child,
      ),
);

/// Builds a [GoRouter] configured with all app routes.
GoRouter createAppRouter({required bool started}) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final shellKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: started ? AppRoutes.overview : AppRoutes.welcome,
    redirect: (context, state) {
      if (state.matchedLocation == AppRoutes.root) {
        return started ? AppRoutes.overview : AppRoutes.welcome;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) => _axisPage(
          state,
          Welcome(() => context.go(AppRoutes.overview)),
          type: SharedAxisTransitionType.scaled,
        ),
      ),
      ShellRoute(
        navigatorKey: shellKey,
        builder: (context, state, child) => Home(
          routeTab: AppTab.fromPath(state.uri.path),
          shellChild: child,
        ),
        routes: [
          for (final tab in AppTab.values)
            GoRoute(
              path: tab.path,
              parentNavigatorKey: shellKey,
              pageBuilder: (context, state) =>
                  const NoTransitionPage(child: SizedBox.shrink()),
            ),
        ],
      ),

      // Applications secondary pages
      GoRoute(
        path: AppRoutes.edit,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) {
          final args = state.extra as EditRouteArgs;
          return _axisPage<Application>(
            state,
            EditPage(
              old: args.old,
              job: args.job,
              target: args.target,
              presetCompany: args.presetCompany,
              presetLink: args.presetLink,
              batch: args.batch,
            ),
            type: SharedAxisTransitionType.scaled,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.timeline,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) => _axisPage<TimelineResult>(
          state,
          Timeline(state.extra as Application),
        ),
      ),
      GoRoute(
        path: AppRoutes.snapshot,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) =>
            _axisPage<void>(state, SnapshotPage(state.extra as Application)),
      ),
      GoRoute(
        path: AppRoutes.basicInfo,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) => _axisPage<Application>(
          state,
          BasicInfoEditPage(state.extra as Application),
        ),
      ),

      // Discovery secondary pages
      GoRoute(
        path: AppRoutes.job,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) {
          final args = state.extra as JobRouteArgs;
          return _axisPage<String>(
            state,
            JobPage(args.job, bookmark: args.bookmark),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.favorites,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) {
          final args = state.extra as FavoritesRouteArgs;
          return _axisPage<(Job, String)>(
            state,
            Favorites(args.saved, args.toggle),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.news,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) =>
            _axisPage<void>(state, const NewsPage()),
      ),
      GoRoute(
        path: AppRoutes.preferences,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) =>
            _axisPage<bool>(state, const PreferencesPage()),
      ),

      // Management / settings secondary pages
      GoRoute(
        path: AppRoutes.batches,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) =>
            _axisPage<String>(state, BatchesPage(state.extra as String)),
      ),
      GoRoute(
        path: AppRoutes.boardSettings,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) =>
            _axisPage<void>(state, const BoardSettings()),
      ),
      GoRoute(
        path: AppRoutes.statusEditor,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) {
          final args = state.extra as StatusEditorRouteArgs;
          return _axisPage<void>(
            state,
            StatusEditor(args.group, index: args.index),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.stats,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) =>
            _axisPage<void>(state, Stats(state.extra as String)),
      ),
      GoRoute(
        path: AppRoutes.transfer,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) =>
            _axisPage<void>(state, const TransferPage()),
      ),
      GoRoute(
        path: AppRoutes.importPreview,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) {
          final args = state.extra as ImportRouteArgs;
          return _axisPage<void>(state, ImportPage(args.fileName, args.plan));
        },
      ),
      GoRoute(
        path: AppRoutes.archive,
        parentNavigatorKey: rootKey,
        pageBuilder: (context, state) {
          final trash = state.uri.queryParameters['trash'] == 'true';
          return _axisPage<void>(state, ArchivePage(trash: trash));
        },
      ),
    ],
  );
}

/// Riverpod provider holding the single [GoRouter] instance per container.
final routerProvider = Provider<GoRouter>((ref) {
  final prefs = ref.read(storage);
  final opts = ref.read(settings);
  final started =
      opts['started'] == true || prefs?.getString('ui.preview.v1') != null;
  final router = createAppRouter(started: started);
  ref.onDispose(router.dispose);
  return router;
});

/// Type-safe navigation helpers on [BuildContext].
///
/// Uses [GoRouter] when present and falls back to [Navigator] only if a page is
/// rendered standalone in an isolated widget test without [GoRouter].
extension AppNav on BuildContext {
  void goTab(AppTab tab) => GoRouter.maybeOf(this)?.go(tab.path);
  void goOverview() => goTab(AppTab.overview);
  void goApplications() => goTab(AppTab.applications);
  void goDiscovery() => goTab(AppTab.discovery);
  void goMe() => goTab(AppTab.me);
  void goWelcome() => GoRouter.maybeOf(this)?.go(AppRoutes.welcome);

  Future<Application?> pushEdit(EditRouteArgs args) =>
      push<Application>(AppRoutes.edit, extra: args);

  Future<TimelineResult?> pushTimeline(Application application) =>
      push<TimelineResult>(AppRoutes.timeline, extra: application);

  Future<void> pushSnapshot(Application application) =>
      push<void>(AppRoutes.snapshot, extra: application);

  Future<Application?> pushBasicInfo(Application application) =>
      push<Application>(AppRoutes.basicInfo, extra: application);

  Future<String?> pushJob(Job job, {Widget? bookmark}) =>
      push<String>(AppRoutes.job, extra: JobRouteArgs(job, bookmark: bookmark));

  Future<(Job, String)?> pushFavorites(
    Set<Job> saved,
    void Function(Job) toggle,
  ) => push<(Job, String)>(
    AppRoutes.favorites,
    extra: FavoritesRouteArgs(saved, toggle),
  );

  Future<void> pushNews() => push<void>(AppRoutes.news);

  Future<bool?> pushPreferences() => push<bool>(AppRoutes.preferences);

  Future<String?> pushBatches(String current) =>
      push<String>(AppRoutes.batches, extra: current);

  Future<void> pushBoardSettings() => push<void>(AppRoutes.boardSettings);

  Future<void> pushStatusEditor(String group, {int? index}) => push<void>(
    AppRoutes.statusEditor,
    extra: StatusEditorRouteArgs(group, index: index),
  );

  Future<void> pushStats(String batch) =>
      push<void>(AppRoutes.stats, extra: batch);

  Future<void> pushTransfer() => push<void>(AppRoutes.transfer);

  Future<void> pushImportPreview(String fileName, ImportPlan plan) =>
      push<void>(
        AppRoutes.importPreview,
        extra: ImportRouteArgs(fileName, plan),
      );

  Future<void> pushArchive({bool trash = false}) =>
      push<void>(trash ? '${AppRoutes.archive}?trash=true' : AppRoutes.archive);
}
