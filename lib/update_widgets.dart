import 'dart:async';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';
import 'haptics.dart';
import 'motion.dart';
import 'update.dart';

/// Compact version pill badge used across banners, tiles, and sheets.
class UpdateVersionBadge extends StatelessWidget {
  final String label;
  final bool highlight;

  const UpdateVersionBadge(this.label, {this.highlight = true, super.key});

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final bg = highlight ? p.dopamineBlueSoft : p.track;
    final fg = highlight ? p.dopamineBlueInk : p.textSecondary;
    final border = highlight
        ? p.dopamineBlue.withValues(alpha: 0.45)
        : p.border;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (highlight) ...[
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                color: p.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
              letterSpacing: 0.1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the GitHub Releases update URL with optimistic feedback.
Future<void> openReleaseDownload(
  BuildContext context,
  WidgetRef ref, {
  bool preferLatestUrl = false,
}) async {
  Haptics.tap();
  final opened = await ref
      .read(appUpdateProvider.notifier)
      .openReleasesPage(preferLatestUrl: preferLatestUrl);
  if (!context.mounted) return;
  if (!opened) {
    notice(context, '无法打开浏览器，请手动访问 $appReleasesUrl');
  }
}

/// Optimistic, non-blocking inline glass banner prompting the user to update.
/// Automatically hides itself with a smooth transition when dismissed or up to date.
class UpdateBanner extends ConsumerWidget {
  final EdgeInsetsGeometry margin;
  final bool compact;

  const UpdateBanner({
    this.margin = const EdgeInsets.only(bottom: 12),
    this.compact = false,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(appUpdateProvider);
    final visible = update.showBanner && update.latest != null;
    final p = paletteOf(context);

    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: visible
          ? Padding(
              padding: margin,
              child: _buildCard(context, ref, p, update),
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildCard(
    BuildContext context,
    WidgetRef ref,
    AppPalette p,
    AppUpdateState update,
  ) {
    final release = update.latest!;
    return Glass(
      InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Haptics.tick();
          showUpdateSheet(context, ref);
        },
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            14,
            compact ? 11 : 13,
            10,
            compact ? 11 : 13,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.dopamineBlueSoft,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: p.dopamineBlue.withValues(alpha: 0.35),
                        width: 0.9,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.system_update_alt_rounded,
                      size: 18,
                      color: p.dopamineBlueInk,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                '发现新版本',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            UpdateVersionBadge(release.displayVersion),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          release.summaryLine,
                          maxLines: compact ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: p.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      tooltip: '暂不提示',
                      icon: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: p.textTertiary,
                      ),
                      onPressed: () {
                        Haptics.tick();
                        ref
                            .read(appUpdateProvider.notifier)
                            .dismissCurrentUpdate();
                      },
                    ),
                  ),
                ],
              ),
              if (!compact) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const SizedBox(width: 47),
                    PressScale(
                      scale: 0.96,
                      haptic: true,
                      child: FilledButton.icon(
                        onPressed: () => openReleaseDownload(context, ref),
                        style: FilledButton.styleFrom(
                          backgroundColor: p.primaryBg,
                          foregroundColor: p.primaryFg,
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 0,
                          ),
                          shape: const StadiumBorder(),
                          textStyle: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 14),
                        label: const Text('前往更新'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () {
                        Haptics.tick();
                        showUpdateSheet(context, ref);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: p.textSecondary,
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('更新内容'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
      radius: 18,
    ).animate().fadeIn(duration: 240.ms, curve: Curves.easeOutCubic);
  }
}

/// Gentle, non-blocking floating top capsule shown once when a new release is detected.
class UpdateFloatingPrompt extends ConsumerWidget {
  final VoidCallback onDismiss;

  const UpdateFloatingPrompt({required this.onDismiss, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(appUpdateProvider);
    final release = update.latest;
    if (release == null || !update.hasUpdate) return const SizedBox.shrink();
    final p = paletteOf(context);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        child: Center(
          child:
              Glass(
                    InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () {
                        Haptics.tap();
                        onDismiss();
                        showUpdateSheet(context, ref);
                      },
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 16,
                              color: p.accent,
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                '新版本 ${release.displayVersion} 已发布',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: p.primaryBg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '去更新',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.primaryFg,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () {
                                Haptics.tick();
                                onDismiss();
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 15,
                                  color: p.textTertiary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    color: p.elevated.withValues(alpha: 0.96),
                    blur: true,
                    radius: 30,
                  )
                  .animate()
                  .fadeIn(duration: 240.ms, curve: Curves.easeOutCubic)
                  .slideY(
                    begin: -0.35,
                    end: 0,
                    duration: 300.ms,
                    curve: Curves.easeOutBack,
                  ),
        ),
      ),
    );
  }
}

/// Settings list tile for checking and opening app updates in `ManagementTab`.
class UpdateSettingsTile extends ConsumerWidget {
  const UpdateSettingsTile({super.key});

  Future<void> _handleTap(BuildContext context, WidgetRef ref) async {
    Haptics.tick();
    final state = ref.read(appUpdateProvider);

    // Optimistic UX: if an update is already known, show the sheet immediately
    // while refreshing in the background.
    if (state.hasUpdate && state.latest != null) {
      unawaited(
        ref.read(appUpdateProvider.notifier).checkForUpdates(silent: true),
      );
      await showUpdateSheet(context, ref);
      return;
    }

    final found = await ref
        .read(appUpdateProvider.notifier)
        .checkForUpdates(silent: false);
    if (!context.mounted) return;

    final next = ref.read(appUpdateProvider);
    if (found && next.latest != null) {
      await showUpdateSheet(context, ref);
    } else if (next.error != null) {
      notice(
        context,
        next.error!,
        actionLabel: '前往 Releases',
        onAction: () => openReleaseDownload(context, ref),
      );
    } else {
      notice(
        context,
        '当前已是最新版本 (${next.currentDisplayVersion})',
        actionLabel: '查看发布页',
        onAction: () => openReleaseDownload(context, ref),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = paletteOf(context);
    final update = ref.watch(appUpdateProvider);
    final hasUpdate = update.hasUpdate && update.latest != null;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: const IconBadge(
        Icons.system_update_alt_rounded,
        size: 36,
        iconSize: 18,
        radius: 11,
      ),
      title: Text(
        '检查更新',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14.5,
          color: p.textPrimary,
        ),
      ),
      subtitle: Text(
        update.checking
            ? '正在检查 GitHub Releases…'
            : hasUpdate
            ? '发现新版本 ${update.latest!.displayVersion} · 点击查看更新'
            : '当前版本 ${update.currentDisplayVersion} · GitHub Releases',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: hasUpdate ? p.accentInk : p.textSecondary,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (update.checking)
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: p.textSecondary,
              ),
            )
          else if (hasUpdate)
            UpdateVersionBadge('新 ${update.latest!.displayVersion}')
          else
            Text(
              update.currentDisplayVersion,
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 13,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: p.textTertiary,
            ),
          ),
        ],
      ),
      onTap: update.checking ? null : () => _handleTap(context, ref),
    );
  }
}

/// Modal bottom sheet displaying release details and linking to GitHub Releases.
Future<void> showUpdateSheet(BuildContext context, WidgetRef ref) async {
  final state = ref.read(appUpdateProvider);
  final release = state.latest;
  if (release == null) {
    await openReleaseDownload(context, ref);
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final p = paletteOf(ctx);
      final published = release.publishedAt != null
          ? '${release.publishedAt!.year}-${release.publishedAt!.month.toString().padLeft(2, '0')}-${release.publishedAt!.day.toString().padLeft(2, '0')}'
          : null;
      final notes = release.body.isNotEmpty
          ? release.body
          : '• 性能优化与体验提升\n• 前往 GitHub Releases 下载最新安装包';

      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.76,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: p.dopamineBlueSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: p.dopamineBlue.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.system_update_alt_rounded,
                        color: p.dopamineBlueInk,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            release.name.isNotEmpty
                                ? release.name
                                : '发现新版本 ${release.displayVersion}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              UpdateVersionBadge(
                                '${state.currentDisplayVersion} → ${release.displayVersion}',
                              ),
                              if (published != null)
                                Text(
                                  '发布于 $published',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textSecondary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border, width: 0.9),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '更新说明',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: p.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        notes,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.55,
                          color: p.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.link_rounded,
                      size: 14,
                      color: p.textTertiary,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        appReleasesUrl,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: p.textTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                PressScale(
                  scale: 0.98,
                  haptic: true,
                  child: FilledButton.icon(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await openReleaseDownload(context, ref);
                    },
                    icon: const Icon(Icons.open_in_new_rounded, size: 18),
                    label: const Text('前往 GitHub Releases 更新'),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          Haptics.tick();
                          Navigator.pop(ctx);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: p.textSecondary,
                        ),
                        child: const Text('稍后提醒'),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          Haptics.tick();
                          ref
                              .read(appUpdateProvider.notifier)
                              .dismissCurrentUpdate();
                          Navigator.pop(ctx);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: p.textTertiary,
                        ),
                        child: const Text('忽略此版本'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
