import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'haptics.dart';
import 'model.dart';
import 'motion.dart';

// Unified "Calm Jade & Warm Mist" fallback tokens.
// Prefer `paletteOf(context)` everywhere in widgets.
const mint = Color(0xffd6f0e8),
    ink = Color(0xff0d5650),
    green = Color(0xff0f766e),
    muted = Color(0xff526661),
    headingInk = Color(0xff122320);

enum AppThemeMode {
  system('system', '跟随系统'),
  light('light', '明亮'),
  cream('cream', '暖纸'),
  dark('dark', '深色');

  final String key;
  final String label;
  const AppThemeMode(this.key, this.label);

  static AppThemeMode fromKey(String? raw) => switch (raw) {
    'light' => AppThemeMode.light,
    'dark' => AppThemeMode.dark,
    'cream' => AppThemeMode.cream,
    _ => AppThemeMode.system,
  };
}

class AppPalette extends ThemeExtension<AppPalette> {
  final AppThemeMode mode;
  final bool isDark;
  final Color bg;
  final Color cardTop;
  final Color cardBottom;
  final Color elevated;
  final Color border;
  final Color divider;
  final Color shadow;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color accentSoft;
  final Color accentInk;
  final Color primaryBg;
  final Color primaryFg;
  final Color pillSelectedBg;
  final Color pillSelectedFg;
  final Color pillBg;
  final Color pillBorder;
  final Color pillFg;
  final Color track;
  final Color navTop;
  final Color navBottom;
  final Color navBorder;
  final Color navIndicatorTop;
  final Color navIndicatorBottom;
  final Color navIndicatorBorder;
  final Color navActiveFg;
  final Color navInactiveFg;
  // Semantic stage & feedback colors (single source of truth)
  final Color stagePending;
  final Color stageApplied;
  final Color stageWritten;
  final Color stageInterview;
  final Color stageOffer;
  final Color stageOfferSoft;
  final Color stageEnded;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color success;

  const AppPalette({
    required this.mode,
    required this.isDark,
    required this.bg,
    required this.cardTop,
    required this.cardBottom,
    required this.elevated,
    required this.border,
    required this.divider,
    required this.shadow,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentSoft,
    required this.accentInk,
    required this.primaryBg,
    required this.primaryFg,
    required this.pillSelectedBg,
    required this.pillSelectedFg,
    required this.pillBg,
    required this.pillBorder,
    required this.pillFg,
    required this.track,
    required this.navTop,
    required this.navBottom,
    required this.navBorder,
    required this.navIndicatorTop,
    required this.navIndicatorBottom,
    required this.navIndicatorBorder,
    required this.navActiveFg,
    required this.navInactiveFg,
    required this.stagePending,
    required this.stageApplied,
    required this.stageWritten,
    required this.stageInterview,
    required this.stageOffer,
    required this.stageOfferSoft,
    required this.stageEnded,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.success,
  });

  static const light = AppPalette(
    mode: AppThemeMode.light,
    isDark: false,
    bg: Color(0xfff1f5f3),
    cardTop: Color(0xffffffff),
    cardBottom: Color(0xfffbfdfd),
    elevated: Color(0xffffffff),
    border: Color(0x140e2a24),
    divider: Color(0x100e2a24),
    shadow: Color(0x0d0e2a24),
    textPrimary: Color(0xff122320),
    textSecondary: Color(0xff526661),
    textTertiary: Color(0xff849691),
    accent: Color(0xff0f766e),
    accentSoft: Color(0xffd6f0e8),
    accentInk: Color(0xff0d5650),
    primaryBg: Color(0xff0f766e),
    primaryFg: Color(0xffffffff),
    pillSelectedBg: Color(0xffd6f0e8),
    pillSelectedFg: Color(0xff0d5650),
    pillBg: Color(0xe6ffffff),
    pillBorder: Color(0x140e2a24),
    pillFg: Color(0xff425752),
    track: Color(0xffe6ecea),
    navTop: Color(0xe8eef3f1),
    navBottom: Color(0xdce5ece9),
    navBorder: Color(0x160e2a24),
    navIndicatorTop: Color(0xffffffff),
    navIndicatorBottom: Color(0xebf7fbfa),
    navIndicatorBorder: Color(0xffffffff),
    navActiveFg: Color(0xff0d5650),
    navInactiveFg: Color(0xff5c706b),
    stagePending: Color(0xffc97a10),
    stageApplied: Color(0xff3b6fa0),
    stageWritten: Color(0xff6d5bd0),
    stageInterview: Color(0xff0f766e),
    stageOffer: Color(0xff059669),
    stageOfferSoft: Color(0xffd1fae5),
    stageEnded: Color(0xff7c8b87),
    warning: Color(0xffb4690e),
    warningSoft: Color(0xfffef3dd),
    danger: Color(0xffc43c4b),
    dangerSoft: Color(0xfffdecee),
    success: Color(0xff059669),
  );

  static const cream = AppPalette(
    mode: AppThemeMode.cream,
    isDark: false,
    bg: Color(0xfff4efe6),
    cardTop: Color(0xfffffdf8),
    cardBottom: Color(0xfffaf6ed),
    elevated: Color(0xfffffdf8),
    border: Color(0x185c4a34),
    divider: Color(0x135c4a34),
    shadow: Color(0x0e4a3824),
    textPrimary: Color(0xff2a231b),
    textSecondary: Color(0xff6e6152),
    textTertiary: Color(0xff9a8d7d),
    accent: Color(0xff1e6b60),
    accentSoft: Color(0xffdfece5),
    accentInk: Color(0xff164e46),
    primaryBg: Color(0xff1e6b60),
    primaryFg: Color(0xfffffdf8),
    pillSelectedBg: Color(0xffdfece5),
    pillSelectedFg: Color(0xff164e46),
    pillBg: Color(0xe6fffdf8),
    pillBorder: Color(0x165c4a34),
    pillFg: Color(0xff564a3d),
    track: Color(0xffe9e2d4),
    navTop: Color(0xe8eee8db),
    navBottom: Color(0xdce5decb),
    navBorder: Color(0x195c4a34),
    navIndicatorTop: Color(0xfffffdf8),
    navIndicatorBottom: Color(0xfff5f1e7),
    navIndicatorBorder: Color(0xf0ffffff),
    navActiveFg: Color(0xff164e46),
    navInactiveFg: Color(0xff746757),
    stagePending: Color(0xffbd7214),
    stageApplied: Color(0xff3c678f),
    stageWritten: Color(0xff6856b8),
    stageInterview: Color(0xff1e6b60),
    stageOffer: Color(0xff1d7d57),
    stageOfferSoft: Color(0xffdceee4),
    stageEnded: Color(0xff84796c),
    warning: Color(0xffa9630c),
    warningSoft: Color(0xfff8ecd3),
    danger: Color(0xffb83c48),
    dangerSoft: Color(0xfff9e6e8),
    success: Color(0xff1d7d57),
  );

  static const dark = AppPalette(
    mode: AppThemeMode.dark,
    isDark: true,
    bg: Color(0xff0d1211),
    cardTop: Color(0xff171f1d),
    cardBottom: Color(0xff131a18),
    elevated: Color(0xff1d2623),
    border: Color(0x17ffffff),
    divider: Color(0x11ffffff),
    shadow: Color(0x61000000),
    textPrimary: Color(0xffeaf1ef),
    textSecondary: Color(0xff96aaa5),
    textTertiary: Color(0xff637772),
    accent: Color(0xff38d2b9),
    accentSoft: Color(0xff15342f),
    accentInk: Color(0xff7cf0dc),
    primaryBg: Color(0xff2bb59f),
    primaryFg: Color(0xff071916),
    pillSelectedBg: Color(0xff183e38),
    pillSelectedFg: Color(0xff7cf0dc),
    pillBg: Color(0xff171f1d),
    pillBorder: Color(0x15ffffff),
    pillFg: Color(0xffbfd0cb),
    track: Color(0xff222d2a),
    navTop: Color(0xe61c2523),
    navBottom: Color(0xdc141b19),
    navBorder: Color(0x1cffffff),
    navIndicatorTop: Color(0xff24332f),
    navIndicatorBottom: Color(0xff1c2925),
    navIndicatorBorder: Color(0x227cf0dc),
    navActiveFg: Color(0xff7cf0dc),
    navInactiveFg: Color(0xff849893),
    stagePending: Color(0xfff0b254),
    stageApplied: Color(0xff6ea8de),
    stageWritten: Color(0xffa793f5),
    stageInterview: Color(0xff38d2b9),
    stageOffer: Color(0xff34d399),
    stageOfferSoft: Color(0xff113328),
    stageEnded: Color(0xff7b8e89),
    warning: Color(0xfff0b254),
    warningSoft: Color(0xff2f2514),
    danger: Color(0xfff0737f),
    dangerSoft: Color(0xff33191d),
    success: Color(0xff34d399),
  );

  static AppPalette resolve(AppThemeMode mode, Brightness systemBrightness) =>
      switch (mode) {
        AppThemeMode.light => light,
        AppThemeMode.cream => cream,
        AppThemeMode.dark => dark,
        AppThemeMode.system =>
          systemBrightness == Brightness.dark ? dark : light,
      };

  static AppPalette forMode(AppThemeMode mode) => resolve(
    mode,
    PlatformDispatcher.instance.platformBrightness,
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) =>
      t < 0.5 ? this : (other is AppPalette ? other : this);
}

AppPalette paletteOf(BuildContext c) =>
    Theme.of(c).extension<AppPalette>() ??
    (Theme.of(c).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light);

bool dark(BuildContext c) => paletteOf(c).isDark;

// Refined muted company avatar palette (harmonizes with Calm Jade).
const companyPalette = [
  0xff0f766e,
  0xff3b6fa0,
  0xff475569,
  0xff6d5bd0,
  0xff0e7490,
  0xff1d7d57,
  0xffb4690e,
  0xffc25938,
  0xffb83c5f,
  0xff5b609e,
  0xff6e6152,
  0xff2f6f8f,
];

// Single custom status color palette (shared across settings & board cards).
const statusPalette = [
  0xffc43c4b, // 0 Rose
  0xffc97a10, // 1 Amber
  0xffb89b2d, // 2 Ochre
  0xff1d7d57, // 3 Emerald
  0xff0f766e, // 4 Jade (default)
  0xff3b6fa0, // 5 Slate Sky
  0xff6d5bd0, // 6 Twilight Violet
  0xff8b5a9f, // 7 Plum
  0xff7c8b87, // 8 Mist Gray
];

Color companyColorFor(String name, Map<String, dynamic> opts) {
  final map = opts['companyColors'];
  if (map is Map) {
    final raw = map[name];
    if (raw is int) return Color(raw);
    if (raw is num) return Color(raw.toInt());
  }
  return Color(companyPalette[name.hashCode.abs() % companyPalette.length]);
}

/// Single source of truth for stage semantic colors across the entire app.
Color stageColorOf(AppPalette p, String name) {
  if (name.startsWith('面试')) return p.stageInterview;
  if (name.startsWith('Offer')) return p.stageOffer;
  if (name.startsWith('笔试')) return p.stageWritten;
  if (name.startsWith('待投递')) return p.stagePending;
  if (name.startsWith('已投递')) return p.stageApplied;
  if (name.startsWith('已结束')) return p.stageEnded;
  return p.accent;
}

Color stageColor(String name) => stageColorOf(AppPalette.light, name);

Color stageSoftOf(AppPalette p, String name) {
  final c = stageColorOf(p, name);
  return c.withValues(alpha: p.isDark ? 0.18 : 0.11);
}

Color statusColorFromIndex(AppPalette p, int? index, String stageName) {
  if (index == null) return stageColorOf(p, stageName);
  final raw = Color(statusPalette[index.abs() % statusPalette.length]);
  if (!p.isDark) return raw;
  final hsl = HSLColor.fromColor(raw);
  return hsl.withLightness((hsl.lightness + 0.22).clamp(0.0, 0.80)).toColor();
}

String _companyGlyph(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '';
  final ch = trimmed.characters.first;
  return RegExp(r'[a-zA-Z]').hasMatch(ch) ? ch.toUpperCase() : ch;
}

class Surface extends StatelessWidget {
  final Widget child;
  const Surface(this.child, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: child,
          ),
        ),
      ),
    );
  }
}

BoxDecoration glassDecoration(
  BuildContext context, {
  double radius = 20,
  Color? color,
  bool blur = false,
}) {
  final p = paletteOf(context);
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    color: color,
    gradient: color != null
        ? null
        : LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: blur
                ? [
                    p.cardTop.withValues(alpha: p.isDark ? 0.90 : 0.92),
                    p.cardBottom.withValues(alpha: p.isDark ? 0.86 : 0.86),
                  ]
                : [p.cardTop, p.cardBottom],
          ),
    border: Border.all(color: p.border, width: 0.9),
  );
}

class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final bool blur;
  final Color? color;
  const Glass(
    this.child, {
    super.key,
    this.radius = 20,
    this.blur = false,
    this.color,
  });
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: glassDecoration(
        context,
        radius: radius,
        color: color,
        blur: blur,
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: p.isDark ? 16 : 18,
            offset: const Offset(0, 6),
            spreadRadius: -4,
          ),
          if (!p.isDark)
            BoxShadow(
              color: p.shadow.withValues(alpha: 0.03),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: blur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: box,
              )
            : box,
      ),
    );
  }
}

class Logo extends ConsumerWidget {
  final String name;
  final Color? colorOverride;
  final double size;
  const Logo(this.name, {this.colorOverride, this.size = 42, super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opts = ref.watch(settings);
    final savedColors = opts['companyColors'];
    final hasCustomColor =
        colorOverride != null ||
        (savedColors is Map && savedColors.containsKey(name));
    final key = hasCustomColor
        ? null
        : const {
            '微信': 'wechat',
            '字节跳动': 'bytedance',
            '小米': 'xiaomi',
            '网易': 'netease',
          }[name];
    final p = paletteOf(context);
    final avatarColor = colorOverride ?? companyColorFor(name, opts);
    final glyph = _companyGlyph(name);
    final radius = size * 0.285;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: key != null
            ? (p.isDark ? Colors.white.withValues(alpha: 0.92) : Colors.white)
            : avatarColor,
        border: Border.all(
          color: key != null
              ? p.border
              : Colors.white.withValues(alpha: p.isDark ? 0.14 : 0.24),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: key != null
          ? Padding(
              padding: EdgeInsets.all(name == '小米' ? 0 : size * 0.14),
              child: SvgPicture.asset('assets/icons/$key.svg'),
            )
          : Center(
              child: glyph.isEmpty
                  ? Icon(
                      Icons.business_rounded,
                      color: Colors.white.withValues(alpha: 0.94),
                      size: size * 0.50,
                    )
                  : Text(
                      glyph,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: size * 0.43,
                        height: 1,
                      ),
                    ),
            ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool showDot;
  const StatusBadge(
    this.label, {
    required this.color,
    this.showDot = true,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: p.isDark ? 0.18 : 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: p.isDark ? 0.30 : 0.18),
          width: 0.7,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 5.5,
              height: 5.5,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
                color: color,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MiniTag extends StatelessWidget {
  final String label;
  final Color? fg;
  final Color? bg;
  const MiniTag(this.label, {this.fg, this.bg, super.key});
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: bg ?? p.track,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: fg ?? p.textSecondary,
          height: 1.2,
        ),
      ),
    );
  }
}

Widget group(List<Widget> rows) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    return Glass(
      Column(
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0)
              Divider(
                indent: 68,
                endIndent: 16,
                height: 1,
                thickness: 0.7,
                color: p.divider,
              ),
            row,
          ],
        ],
      ),
    );
  },
);

Widget section(
  String title, {
  VoidCallback? onTap,
  bool open = true,
  Color? dotColor,
  Widget? trailing,
}) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    final resolvedDot = dotColor ?? stageColorOf(p, title);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 6, 9),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: resolvedDot,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.1,
                  color: p.textPrimary,
                ),
              ),
            ),
            ?trailing,
            if (onTap != null)
              AnimatedRotation(
                turns: open ? 0 : 0.5,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Icon(
                  Icons.keyboard_arrow_up_rounded,
                  color: p.textSecondary,
                  size: 22,
                ),
              ),
          ],
        ),
      ),
    );
  },
);

Widget heading(String title, {String? subtitle, Widget? action}) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 2, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: p.textPrimary,
                    height: 1.15,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (action != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 148),
              child: action,
            ),
        ],
      ),
    );
  },
);

Widget pill(
  String label,
  VoidCallback tap, {
  bool selected = false,
  IconData? icon,
  Color? dotColor,
}) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    final bg = selected ? p.pillSelectedBg : p.pillBg;
    final fg = selected ? p.pillSelectedFg : p.pillFg;
    final border = selected
        ? p.accent.withValues(alpha: p.isDark ? 0.35 : 0.20)
        : p.pillBorder;
    return PressScale(
      scale: 0.95,
      haptic: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(40),
          color: bg,
          border: Border.all(color: border, width: 0.8),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: TextButton(
            onPressed: tap,
            style: TextButton.styleFrom(
              foregroundColor: fg,
              minimumSize: const Size(48, 35),
              padding: const EdgeInsets.symmetric(horizontal: 13),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dotColor != null) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      letterSpacing: 0.05,
                    ),
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 2),
                  Icon(icon, size: 16),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  },
);

Widget back() => const Align(
  alignment: Alignment.centerLeft,
  child: PressScale(
    scale: 0.93,
    haptic: true,
    child: Glass(BackButton(), radius: 30),
  ),
);

Future<String?> choose(
  BuildContext c,
  String title,
  List<String> values,
  String current,
) => showModalBottomSheet<String>(
  context: c,
  showDragHandle: true,
  builder: (context) {
    final p = paletteOf(context);
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
          ),
          for (final v in values)
            ListTile(
              title: Text(
                v,
                style: TextStyle(
                  fontWeight: v == current ? FontWeight.w700 : FontWeight.w500,
                  color: v == current ? p.accentInk : p.textPrimary,
                ),
              ),
              trailing: v == current
                  ? Icon(Icons.check_rounded, color: p.accent)
                  : null,
              onTap: () {
                Haptics.tap();
                Navigator.pop(context, v);
              },
            ),
        ],
      ),
    );
  },
);

Future<String?> input(
  BuildContext c,
  String title,
  String initial,
  String hint,
) {
  var value = initial;
  return showModal<String>(
    context: c,
    configuration: const FadeScaleTransitionConfiguration(
      transitionDuration: Duration(milliseconds: 240),
      reverseTransitionDuration: Duration(milliseconds: 180),
    ),
    builder: (c) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onChanged: (s) => value = s,
      ),
      actions: [
        TextButton(
          onPressed: () {
            Haptics.tick();
            Navigator.pop(c);
          },
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () {
            Haptics.success();
            Navigator.pop(c, value.trim());
          },
          child: const Text('保存'),
        ),
      ],
    ),
  );
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = '确认',
  bool destructive = false,
}) async {
  final p = paletteOf(context);
  final ok = await showModal<bool>(
    context: context,
    configuration: const FadeScaleTransitionConfiguration(
      transitionDuration: Duration(milliseconds: 220),
      reverseTransitionDuration: Duration(milliseconds: 160),
    ),
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message, style: TextStyle(color: p.textSecondary)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          style: destructive
              ? TextButton.styleFrom(foregroundColor: p.danger)
              : TextButton.styleFrom(foregroundColor: p.accent),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok == true;
}

class PageBody extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? action;
  final String? subtitle;
  const PageBody(
    this.title,
    this.children, {
    this.action,
    this.subtitle,
    super.key,
  });
  @override
  Widget build(BuildContext context) => Surface(
    SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          back(),
          heading(title, action: action, subtitle: subtitle).enter(index: 0),
          for (final (i, child) in children.indexed)
            child.enter(index: i + 1, slideY: 0.04),
        ],
      ),
    ),
  );
}

Widget identity(
  String name,
  String role,
  String city, {
  VoidCallback? onAvatarTap,
  Widget? trailing,
}) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    final avatar = onAvatarTap == null
        ? Logo(name, size: 46)
        : GestureDetector(
            onTap: () {
              Haptics.tap();
              onAvatarTap();
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Logo(name, size: 46),
                Positioned(
                  right: -3,
                  bottom: -3,
                  child: Container(
                    width: 19,
                    height: 19,
                    decoration: BoxDecoration(
                      color: p.elevated,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.border, width: 1),
                    ),
                    child: Icon(
                      Icons.palette_outlined,
                      size: 11,
                      color: p.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          );
    return group([
      ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: avatar,
        title: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: p.textPrimary,
          ),
        ),
        subtitle: Text(
          [role, city].where((s) => s.isNotEmpty).join(' · '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: p.textSecondary, fontSize: 13),
        ),
        trailing: trailing,
      ),
    ]);
  },
);

Future<AppThemeMode?> pickThemeMode(
  BuildContext context,
  AppThemeMode current,
) => showModalBottomSheet<AppThemeMode>(
  context: context,
  showDragHandle: true,
  builder: (ctx) {
    final p = paletteOf(ctx);
    const options = [
      (
        AppThemeMode.system,
        Color(0xffe7efec),
        Color(0xff122320),
        Icons.brightness_auto_rounded,
        '自动适配',
      ),
      (
        AppThemeMode.light,
        Color(0xfff1f5f3),
        Color(0xff0f766e),
        Icons.light_mode_outlined,
        '清屿翠青',
      ),
      (
        AppThemeMode.cream,
        Color(0xfff4efe6),
        Color(0xff1e6b60),
        Icons.wb_sunny_outlined,
        '温润纸感',
      ),
      (
        AppThemeMode.dark,
        Color(0xff131a18),
        Color(0xff7cf0dc),
        Icons.dark_mode_outlined,
        '曜石松烟',
      ),
    ];
    Widget card((AppThemeMode, Color, Color, IconData, String) item) {
      final (mode, swatchBg, swatchFg, icon, desc) = item;
      final selected = current == mode;
      return Expanded(
        child: PressScale(
          scale: 0.96,
          haptic: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.pop(ctx, mode),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: swatchBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? p.accent : p.border,
                  width: selected ? 2 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: p.shadow,
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? Icons.check_circle_rounded : icon,
                    color: selected ? p.accent : swatchFg.withValues(alpha: 0.8),
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mode.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: mode == AppThemeMode.dark
                                ? const Color(0xffeaf1ef)
                                : const Color(0xff1e2925),
                          ),
                        ),
                        Text(
                          desc,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: mode == AppThemeMode.dark
                                ? const Color(0xff96aaa5)
                                : const Color(0xff5f706b),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
              child: Text(
                '外观主题',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
            ),
            Row(spacing: 10, children: [card(options[0]), card(options[1])]),
            const SizedBox(height: 10),
            Row(spacing: 10, children: [card(options[2]), card(options[3])]),
          ],
        ),
      ),
    );
  },
);

Future<int?> pickCompanyColor(
  BuildContext context,
  String company,
  int currentArgb,
) => showModalBottomSheet<int>(
  context: context,
  showDragHandle: true,
  builder: (ctx) {
    final p = paletteOf(ctx);
    var selected = currentArgb;
    final glyph = _companyGlyph(company);
    return StatefulBuilder(
      builder: (ctx, setState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Color(selected),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                        width: 0.8,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: glyph.isEmpty
                        ? const Icon(
                            Icons.business_rounded,
                            color: Colors.white,
                            size: 22,
                          )
                        : Text(
                            glyph,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 19,
                            ),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '编辑公司颜色',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: p.textPrimary,
                          ),
                        ),
                        if (company.isNotEmpty)
                          Text(
                            company,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: p.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final argb in companyPalette)
                    PressScale(
                      scale: 0.9,
                      haptic: true,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => selected = argb),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(argb),
                            border: Border.all(
                              color: selected == argb
                                  ? p.textPrimary
                                  : Colors.transparent,
                              width: 2.2,
                            ),
                          ),
                          child: selected == argb
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  Haptics.success();
                  Navigator.pop(ctx, selected);
                },
                child: const Text('应用颜色'),
              ),
            ],
          ),
        ),
      ),
    );
  },
);

const gap = SizedBox(height: 16);
Future<T?> pushPage<T>(BuildContext c, Widget page) =>
    Navigator.of(c).push<T>(sharedAxisRoute<T>(page));
void notice(
  BuildContext c,
  String msg, {
  String? actionLabel,
  VoidCallback? onAction,
}) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(
    SnackBar(
      content: Text(msg),
      action: actionLabel != null && onAction != null
          ? SnackBarAction(
              label: actionLabel,
              onPressed: onAction,
            )
          : null,
    ),
  );

Widget setting(IconData icon, String label, String value, VoidCallback? tap) =>
    Builder(
      builder: (context) {
        final p = paletteOf(context);
        return ListTile(
          leading: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: p.accent, size: 18),
          ),
          title: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: p.textPrimary,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (value.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 118),
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ),
              if (tap != null)
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: p.textTertiary,
                  ),
                ),
            ],
          ),
          onTap: tap == null
              ? null
              : () {
                  Haptics.tick();
                  tap();
                },
        );
      },
    );

Widget findBox(String hint, ValueChanged<String> onChanged) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    return Glass(
      TextField(
        style: TextStyle(color: p.textPrimary),
        decoration: InputDecoration(
          prefixIcon: Icon(Icons.search_rounded, color: p.textSecondary),
          hintText: hint,
          hintStyle: TextStyle(color: p.textTertiary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
        onChanged: onChanged,
      ),
      radius: 40,
    );
  },
);

Widget primary(String text, VoidCallback? onTap) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: PressScale(
        scale: 0.97,
        haptic: onTap != null,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: onTap == null ? p.track : p.primaryBg,
            foregroundColor: onTap == null ? p.textTertiary : p.primaryFg,
            minimumSize: const Size.fromHeight(52),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: Text(text),
        ),
      ),
    );
  },
);

Widget heroArt(IconData icon) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    final layers = p.isDark
        ? [
            const Color(0xff1c3631),
            const Color(0xff1a2623),
            const Color(0xff141d1a),
          ]
        : p.mode == AppThemeMode.cream
        ? [
            const Color(0xffe1ede7),
            const Color(0xffefe8db),
            const Color(0xfff7f3ea),
          ]
        : [
            const Color(0xffd6f0e8),
            const Color(0xffe8f3f0),
            const Color(0xfff6faf9),
          ];
    return SizedBox(
      height: 170,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            for (final i in [2, 1, 0])
              Transform.translate(
                offset: Offset(i * 20 - 20, 14 - i * 15),
                child: Transform.rotate(
                  angle: -0.14 + i * 0.04,
                  child:
                      Glass(
                            SizedBox(
                              width: 118,
                              height: 90,
                              child: i == 0
                                  ? Icon(icon, color: p.accent, size: 46)
                                  : null,
                            ),
                            color: layers[i],
                            radius: 24,
                          )
                          .animate(delay: ((2 - i) * 90).ms)
                          .fadeIn(duration: 340.ms, curve: Curves.easeOutCubic)
                          .scale(
                            begin: const Offset(0.84, 0.84),
                            end: const Offset(1, 1),
                            duration: 420.ms,
                            curve: Curves.easeOutBack,
                          )
                          .slideY(
                            begin: 0.16,
                            end: 0,
                            duration: 380.ms,
                            curve: Curves.easeOutCubic,
                          ),
                ),
              ),
          ],
        ),
      ),
    );
  },
);
