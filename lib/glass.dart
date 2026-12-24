import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'haptics.dart';
import 'model.dart';
import 'motion.dart';

// Gentle Swiss Minimalism + Liquid Glass fallback tokens.
// Prefer `paletteOf(context)` everywhere in widgets.
const mint = Color(0xffe2e5eb),
    ink = Color(0xff2c2f36),
    green = Color(0xff4e74a8),
    muted = Color(0xff6e727b),
    headingInk = Color(0xff2c2f36);

enum AppThemeMode {
  light('light', '明亮'),
  cream('cream', '暖纸');

  final String key;
  final String label;
  const AppThemeMode(this.key, this.label);

  static AppThemeMode fromKey(String? raw) => switch (raw) {
    'cream' => AppThemeMode.cream,
    _ => AppThemeMode.light,
  };
}

class AppPalette extends ThemeExtension<AppPalette> {
  final AppThemeMode mode;
  final Color bg;
  final Color ambientTop;
  final Color ambientBottom;
  final Color cardTop;
  final Color cardBottom;
  final Color glassRimTop;
  final Color glassRimBottom;
  final Color glassHighlight;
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
  // Restrained Swiss micro-signal semantic colors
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
    required this.bg,
    required this.ambientTop,
    required this.ambientBottom,
    required this.cardTop,
    required this.cardBottom,
    required this.glassRimTop,
    required this.glassRimBottom,
    required this.glassHighlight,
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

  // 瑞士极简 · 柔雾玻璃 (Soft Swiss Light)
  static const light = AppPalette(
    mode: AppThemeMode.light,
    bg: Color(0xfff4f4f2),
    ambientTop: Color(0x146e88b5),
    ambientBottom: Color(0x106a7280),
    cardTop: Color(0xe6ffffff),
    cardBottom: Color(0xccf5f6f8),
    glassRimTop: Color(0xebffffff),
    glassRimBottom: Color(0x092c2f36),
    glassHighlight: Color(0xccffffff),
    elevated: Color(0xf8fbfbfc),
    border: Color(0x0a2c2f36),
    divider: Color(0x0c2c2f36),
    shadow: Color(0x0b2c2f36),
    textPrimary: Color(0xff2c2f36),
    textSecondary: Color(0xff6e727b),
    textTertiary: Color(0xff9ea2aa),
    accent: Color(0xff3f444d),
    accentSoft: Color(0xffe4e7ec),
    accentInk: Color(0xff2c2f36),
    primaryBg: Color(0xff3c4048),
    primaryFg: Color(0xfffafafb),
    pillSelectedBg: Color(0xffe2e5eb),
    pillSelectedFg: Color(0xff252830),
    pillBg: Color(0xbaffffff),
    pillBorder: Color(0x122c2f36),
    pillFg: Color(0xff5f636c),
    track: Color(0x0f2c2f36),
    navTop: Color(0xa6ffffff),
    navBottom: Color(0x82eceef1),
    navBorder: Color(0xd6ffffff),
    navIndicatorTop: Color(0xf5ffffff),
    navIndicatorBottom: Color(0xd4f4f5f7),
    navIndicatorBorder: Color(0xf2ffffff),
    navActiveFg: Color(0xff2c2f36),
    navInactiveFg: Color(0xff777b85),
    stagePending: Color(0xffb88b4e),
    stageApplied: Color(0xff6a7b8e),
    stageWritten: Color(0xff7b72ad),
    stageInterview: Color(0xff4e74a8),
    stageOffer: Color(0xff458e72),
    stageOfferSoft: Color(0xe8eef6f2),
    stageEnded: Color(0xff9aa0a8),
    warning: Color(0xffb08040),
    warningSoft: Color(0xe6f8f3e9),
    danger: Color(0xffbe5b53),
    dangerSoft: Color(0xe6f9efee),
    success: Color(0xff458e72),
  );

  // 瑞士印刷 · 温润纸感 (Soft Archival Paper)
  static const cream = AppPalette(
    mode: AppThemeMode.cream,
    bg: Color(0xfff5f1ea),
    ambientTop: Color(0x14a88f6c),
    ambientBottom: Color(0x0f4d4338),
    cardTop: Color(0xe8fffdf8),
    cardBottom: Color(0xccf7f3ec),
    glassRimTop: Color(0xf0fffefb),
    glassRimBottom: Color(0x0a40382e),
    glassHighlight: Color(0xd9fffefb),
    elevated: Color(0xf8fffdf9),
    border: Color(0x0b383028),
    divider: Color(0x0d383028),
    shadow: Color(0x0c383028),
    textPrimary: Color(0xff332e27),
    textSecondary: Color(0xff766f66),
    textTertiary: Color(0xffa19a90),
    accent: Color(0xff4a433a),
    accentSoft: Color(0xffe7e1d6),
    accentInk: Color(0xff2e2923),
    primaryBg: Color(0xff453f37),
    primaryFg: Color(0xfffdfbf7),
    pillSelectedBg: Color(0xffe6e0d5),
    pillSelectedFg: Color(0xff2e2923),
    pillBg: Color(0xbafffdf8),
    pillBorder: Color(0x12383028),
    pillFg: Color(0xff635c53),
    track: Color(0x10383028),
    navTop: Color(0xa6fffdf8),
    navBottom: Color(0x82ece6db),
    navBorder: Color(0xd9fffdf9),
    navIndicatorTop: Color(0xf7fffdf9),
    navIndicatorBottom: Color(0xd4f4efe6),
    navIndicatorBorder: Color(0xf2ffffff),
    navActiveFg: Color(0xff2e2923),
    navInactiveFg: Color(0xff7f786e),
    stagePending: Color(0xffb28346),
    stageApplied: Color(0xff6e7b88),
    stageWritten: Color(0xff7b70a3),
    stageInterview: Color(0xff5274a3),
    stageOffer: Color(0xff4b876e),
    stageOfferSoft: Color(0xe8eff5f0),
    stageEnded: Color(0xff9c958b),
    warning: Color(0xffa87a3d),
    warningSoft: Color(0xe6f7f1e5),
    danger: Color(0xffb85d54),
    dangerSoft: Color(0xe6f8eeec),
    success: Color(0xff4b876e),
  );

  static AppPalette resolve(AppThemeMode mode) => switch (mode) {
    AppThemeMode.cream => cream,
    AppThemeMode.light => light,
  };

  static AppPalette forMode(AppThemeMode mode) => resolve(mode);

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) =>
      t < 0.5 ? this : (other is AppPalette ? other : this);
}

AppPalette paletteOf(BuildContext c) =>
    Theme.of(c).extension<AppPalette>() ?? AppPalette.light;

// Soft mineral architectural palette for non-SVG company marks.
const companyPalette = [
  0xff4a515c, // Soft Graphite
  0xff5d6f82, // Mist Slate
  0xff4e74a8, // Soft Steel Blue
  0xff5e606b, // Cool Stone
  0xff6c7885, // Fog Blue-Gray
  0xff4b8779, // Soft Mineral Teal
  0xff70737d, // Pewter
  0xff966c58, // Muted Clay
  0xff9c6371, // Dusty Rose-Plum
  0xff6b699e, // Soft Slate Indigo
  0xff787066, // Warm Taupe
  0xff4f738a, // Muted Prussian
];

// Single custom status color palette (shared across settings & board cards).
const statusPalette = [
  0xffbe5b53, // 0 Muted Coral
  0xffb88b4e, // 1 Sand Ochre
  0xff9a8f5e, // 2 Soft Olive
  0xff458e72, // 3 Sage Emerald
  0xff4e74a8, // 4 Soft Steel Blue (default)
  0xff6a7b8e, // 5 Mist Slate
  0xff7b72ad, // 6 Dusty Indigo
  0xff4a515c, // 7 Soft Graphite
  0xff9aa0a8, // 8 Quiet Ash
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
  return c.withValues(alpha: 0.08);
}

Color statusColorFromIndex(AppPalette p, int? index, String stageName) {
  if (index == null) return stageColorOf(p, stageName);
  return Color(statusPalette[index.abs() % statusPalette.length]);
}

/// Subtle architectural gallery lighting behind translucent Liquid Glass surfaces.
class Surface extends StatelessWidget {
  final Widget child;
  const Surface(this.child, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Ultra-restrained optical light pools so BackdropFilter refracts real depth.
          Positioned(
            top: -120,
            right: -90,
            child: IgnorePointer(
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      p.ambientTop,
                      p.ambientTop.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -110,
            left: -80,
            child: IgnorePointer(
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      p.ambientBottom,
                      p.ambientBottom.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Directional specular rim painter creating authentic curved Liquid Glass edges.
class _GlassRimPainter extends CustomPainter {
  final double radius;
  final Color topColor;
  final Color bottomColor;
  final double strokeWidth;

  const _GlassRimPainter({
    required this.radius,
    required this.topColor,
    required this.bottomColor,
    this.strokeWidth = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular((radius - strokeWidth / 2).clamp(0, radius)),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          topColor,
          topColor.withValues(alpha: topColor.a * 0.25),
          bottomColor,
        ],
        stops: const [0.0, 0.42, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _GlassRimPainter old) =>
      old.radius != radius ||
      old.topColor != topColor ||
      old.bottomColor != bottomColor ||
      old.strokeWidth != strokeWidth;
}

BoxDecoration glassDecoration(
  BuildContext context, {
  double radius = 22,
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
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: blur
                ? [
                    p.cardTop.withValues(alpha: 0.72),
                    p.cardBottom.withValues(alpha: 0.56),
                  ]
                : [p.cardTop, p.cardBottom],
          ),
    border: Border.all(
      color: p.border,
      width: 0.7,
    ),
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
    this.radius = 22,
    this.blur = false,
    this.color,
  });
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final isSolidColor = color != null && color == p.primaryBg;
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: glassDecoration(
        context,
        radius: radius,
        color: color,
        blur: blur,
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    final content = isSolidColor
        ? box
        : CustomPaint(
            foregroundPainter: _GlassRimPainter(
              radius: radius,
              topColor: p.glassRimTop,
              bottomColor: p.glassRimBottom,
              strokeWidth: 1.1,
            ),
            child: box,
          );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 26,
            offset: const Offset(0, 10),
            spreadRadius: -8,
          ),
          BoxShadow(
            color: p.shadow.withValues(alpha: p.shadow.a * 0.45),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: blur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: content,
              )
            : content,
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
    final radius = size * 0.27;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: key != null ? Colors.white : avatarColor,
        border: Border.all(
          color: key != null
              ? p.border
              : Colors.white.withValues(alpha: 0.26),
          width: 0.75,
        ),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 8,
            offset: const Offset(0, 3),
            spreadRadius: -2,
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
              child: Icon(
                Icons.business_rounded,
                color: Colors.white.withValues(alpha: 0.94),
                size: size * 0.50,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: 0.16),
          width: 0.65,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 5,
              height: 5,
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
                letterSpacing: 0.1,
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
          letterSpacing: 0.15,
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
                height: 0.6,
                thickness: 0.6,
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
        padding: const EdgeInsets.fromLTRB(4, 22, 6, 9),
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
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
                  fontSize: 15.5,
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
                  size: 21,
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
      padding: const EdgeInsets.fromLTRB(4, 16, 2, 16),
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
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.9,
                    color: p.textPrimary,
                    height: 1.12,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        letterSpacing: 0.1,
                        color: p.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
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
        ? p.textPrimary.withValues(alpha: 0.14)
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
          border: Border.all(color: border, width: selected ? 0.85 : 0.7),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: p.shadow.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                    spreadRadius: -2,
                  ),
                ]
              : [
                  BoxShadow(
                    color: p.glassHighlight.withValues(alpha: 0.40),
                    blurRadius: 0,
                    offset: const Offset(0, -0.5),
                  ),
                ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: TextButton(
            onPressed: tap,
            style: TextButton.styleFrom(
              foregroundColor: fg,
              minimumSize: const Size(48, 35),
              padding: const EdgeInsets.symmetric(horizontal: 13.5),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dotColor != null) ...[
                  Container(
                    width: 5.5,
                    height: 5.5,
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
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      letterSpacing: 0.15,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 2),
                  Icon(icon, size: 15.5),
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
    child: Glass(BackButton(), radius: 30, blur: true),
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
                letterSpacing: -0.3,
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
                  color: p.textPrimary,
                ),
              ),
              trailing: v == current
                  ? Icon(Icons.check_rounded, color: p.textPrimary)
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
              : TextButton.styleFrom(foregroundColor: p.textPrimary),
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
                      border: Border.all(color: p.border, width: 0.9),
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
            letterSpacing: -0.3,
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
        AppThemeMode.light,
        Color(0xfff4f4f2),
        Color(0xff2c2f36),
        Icons.light_mode_outlined,
        '柔雾玻璃',
      ),
      (
        AppThemeMode.cream,
        Color(0xfff5f1ea),
        Color(0xff332e27),
        Icons.wb_sunny_outlined,
        '温润纸感',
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
                  color: selected ? p.textPrimary : p.border,
                  width: selected ? 1.8 : 0.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: p.shadow,
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? Icons.check_circle_rounded : icon,
                    color: swatchFg.withValues(alpha: selected ? 1.0 : 0.72),
                    size: 21,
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
                            color: swatchFg,
                          ),
                        ),
                        Text(
                          desc,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: swatchFg.withValues(alpha: 0.56),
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
                  letterSpacing: -0.3,
                  color: p.textPrimary,
                ),
              ),
            ),
            Row(spacing: 10, children: [card(options[0]), card(options[1])]),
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
                    child: const Icon(
                      Icons.business_rounded,
                      color: Colors.white,
                      size: 22,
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
              color: p.track,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: p.textPrimary, size: 17.5),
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
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              if (tap != null)
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 19,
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
      blur: true,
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
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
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
    final layers = p.mode == AppThemeMode.cream
        ? [
            const Color(0xe6fffdf9),
            const Color(0xccf7f3eb),
            const Color(0x99efe9de),
          ]
        : [
            const Color(0xe6ffffff),
            const Color(0xccf3f3f4),
            const Color(0x99e7e8eb),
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
                                  ? Icon(icon, color: p.textPrimary, size: 42)
                                  : null,
                            ),
                            color: layers[i],
                            radius: 24,
                            blur: i == 0,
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
