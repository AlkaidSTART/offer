import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'haptics.dart';
import 'model.dart';
import 'motion.dart';

// Quiet monochrome light and warm-white design tokens.
// Prefer `paletteOf(context)` everywhere in widgets.
const mint = Color(0xfff2f2f7),
    ink = Color(0xff1d1d1f),
    green = Color(0xff48484a),
    muted = Color(0xff6e6e73),
    headingInk = Color(0xff1d1d1f);

enum AppThemeMode {
  light('light', '纯白'),
  cream('cream', '暖白');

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

  // 纯白 · 石墨灰 (Pure White)
  static const light = AppPalette(
    mode: AppThemeMode.light,
    bg: Color(0xffffffff),
    ambientTop: Color(0x00000000),
    ambientBottom: Color(0x00000000),
    cardTop: Color(0xffffffff),
    cardBottom: Color(0xffffffff),
    glassRimTop: Color(0xffffffff),
    glassRimBottom: Color(0x00111827),
    glassHighlight: Color(0x00ffffff),
    elevated: Color(0xffffffff),
    border: Color(0x14000000),
    divider: Color(0x10000000),
    shadow: Color(0x0a000000),
    textPrimary: Color(0xff1d1d1f),
    textSecondary: Color(0xff6e6e73),
    textTertiary: Color(0xff8e8e93),
    accent: Color(0xff1d1d1f),
    accentSoft: Color(0xfff2f2f7),
    accentInk: Color(0xff3a3a3c),
    primaryBg: Color(0xff1d1d1f),
    primaryFg: Color(0xffffffff),
    pillSelectedBg: Color(0xffe8e8ed),
    pillSelectedFg: Color(0xff1d1d1f),
    pillBg: Color(0xffffffff),
    pillBorder: Color(0x16000000),
    pillFg: Color(0xff48484a),
    track: Color(0xfff5f5f7),
    navTop: Color(0xebffffff),
    navBottom: Color(0xe0ffffff),
    navBorder: Color(0x18000000),
    navIndicatorTop: Color(0xfff2f2f7),
    navIndicatorBottom: Color(0xfff2f2f7),
    navIndicatorBorder: Color(0x00000000),
    navActiveFg: Color(0xff1d1d1f),
    navInactiveFg: Color(0xff6e6e73),
    stagePending: Color(0xff8e8e93),
    stageApplied: Color(0xff6e6e73),
    stageWritten: Color(0xff636366),
    stageInterview: Color(0xff48484a),
    stageOffer: Color(0xff1d1d1f),
    stageOfferSoft: Color(0xfff2f2f7),
    stageEnded: Color(0xffaeaeb2),
    warning: Color(0xff636366),
    warningSoft: Color(0xfff2f2f7),
    danger: Color(0xffc9343a),
    dangerSoft: Color(0xfffff2f2),
    success: Color(0xff48484a),
  );

  // 暖白 · 珍珠灰 (Warm White)
  static const cream = AppPalette(
    mode: AppThemeMode.cream,
    bg: Color(0xfffaf9f6),
    ambientTop: Color(0x00000000),
    ambientBottom: Color(0x00000000),
    cardTop: Color(0xfffffefc),
    cardBottom: Color(0xfffffefc),
    glassRimTop: Color(0xffffffff),
    glassRimBottom: Color(0x00241f1a),
    glassHighlight: Color(0x00ffffff),
    elevated: Color(0xfffffefc),
    border: Color(0x16241f1a),
    divider: Color(0x10241f1a),
    shadow: Color(0x0a241f1a),
    textPrimary: Color(0xff242321),
    textSecondary: Color(0xff706d67),
    textTertiary: Color(0xff96928b),
    accent: Color(0xff242321),
    accentSoft: Color(0xfff2f0ec),
    accentInk: Color(0xff44413c),
    primaryBg: Color(0xff242321),
    primaryFg: Color(0xfffffefc),
    pillSelectedBg: Color(0xffeae8e3),
    pillSelectedFg: Color(0xff242321),
    pillBg: Color(0xfffffefc),
    pillBorder: Color(0x18241f1a),
    pillFg: Color(0xff5d5a55),
    track: Color(0xfff1efeb),
    navTop: Color(0xebfffefc),
    navBottom: Color(0xe0faf9f6),
    navBorder: Color(0x1a242321),
    navIndicatorTop: Color(0xfff0eee9),
    navIndicatorBottom: Color(0xfff0eee9),
    navIndicatorBorder: Color(0x00000000),
    navActiveFg: Color(0xff242321),
    navInactiveFg: Color(0xff706d67),
    stagePending: Color(0xff96928b),
    stageApplied: Color(0xff706d67),
    stageWritten: Color(0xff625f5a),
    stageInterview: Color(0xff4d4b47),
    stageOffer: Color(0xff242321),
    stageOfferSoft: Color(0xfff2f0ec),
    stageEnded: Color(0xffb0ada7),
    warning: Color(0xff625f5a),
    warningSoft: Color(0xfff2f0ec),
    danger: Color(0xffc9343a),
    dangerSoft: Color(0xfffff2f2),
    success: Color(0xff4d4b47),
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

// Cohesive mineral ink palette for non-SVG company marks.
const companyPalette = [
  0xff3a3a3c,
  0xff48484a,
  0xff636366,
  0xff6e6e73,
  0xff8e8e93,
  0xff525255,
];

// Single custom status color palette (shared across settings & board cards).
const statusPalette = [
  0xff6e6e73,
  0xff636366,
  0xff8e8e93,
  0xff48484a,
  0xff3a3a3c,
  0xff525255,
  0xff747479,
  0xff1d1d1f,
  0xffaeaeb2,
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

/// Quiet architectural ground with no decorative color glow.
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
  double radius = 16,
  Color? color,
  bool blur = false,
}) {
  final p = paletteOf(context);
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    color: color ?? (blur ? p.cardTop.withValues(alpha: 0.86) : p.elevated),
    border: Border.all(
      color: color != null && color == p.primaryBg
          ? Colors.transparent
          : p.border,
      width: 1.0,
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
    this.radius = 16,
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
            blurRadius: 7,
            offset: const Offset(0, 2),
            spreadRadius: -3,
          ),
          BoxShadow(
            color: p.shadow.withValues(alpha: p.shadow.a * 0.65),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: blur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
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
    final radius = size * 0.27;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: key != null ? Colors.white : avatarColor,
        border: Border.all(
          color: key != null ? p.border : Colors.white.withValues(alpha: 0.26),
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
        border: Border.all(color: color.withValues(alpha: 0.16), width: 0.65),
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
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: p.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            ?trailing,
            if (onTap != null)
              AnimatedRotation(
                turns: open ? 0 : 0.5,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                child: Icon(
                  Icons.keyboard_arrow_up_rounded,
                  color: p.textTertiary,
                  size: 19,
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
      padding: const EdgeInsets.fromLTRB(4, 18, 2, 16),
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
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.7,
                    color: p.textPrimary,
                    height: 1.14,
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
    final border = selected ? Colors.transparent : p.pillBorder;
    return PressScale(
      scale: 0.96,
      haptic: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: bg,
          border: Border.all(color: border, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: p.shadow.withValues(alpha: selected ? 0.10 : 0.04),
              blurRadius: selected ? 6 : 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: TextButton(
            onPressed: tap,
            style: TextButton.styleFrom(
              foregroundColor: fg,
              minimumSize: const Size(44, 34),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dotColor != null && !selected) ...[
                  Container(
                    width: 5,
                    height: 5,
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
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (icon != null) ...[
                  const SizedBox(width: 3),
                  Icon(icon, size: 15),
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
      (AppThemeMode.light, AppPalette.light, '纯白 · 石墨灰'),
      (AppThemeMode.cream, AppPalette.cream, '暖白 · 珍珠灰'),
    ];
    Widget card((AppThemeMode, AppPalette, String) item) {
      final (mode, preview, desc) = item;
      final selected = current == mode;
      return Expanded(
        child: PressScale(
          scale: 0.97,
          haptic: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.pop(ctx, mode),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: preview.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? p.textPrimary : preview.border,
                  width: selected ? 1.8 : 1.0,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Miniature live UI preview showing the real surface difference
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: preview.elevated,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: preview.border, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: preview.accent,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: preview.textPrimary.withValues(
                                    alpha: 0.75,
                                  ),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 4,
                          width: 48,
                          decoration: BoxDecoration(
                            color: preview.textSecondary.withValues(
                              alpha: 0.35,
                            ),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mode.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: preview.textPrimary,
                              ),
                            ),
                            Text(
                              desc,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: preview.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (selected)
                        Icon(
                          Icons.check_circle_rounded,
                          color: preview.textPrimary,
                          size: 18,
                        ),
                    ],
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
          ? SnackBarAction(label: actionLabel, onPressed: onAction)
          : null,
    ),
  );

Widget setting(IconData icon, String label, String value, VoidCallback? tap) =>
    Builder(
      builder: (context) {
        final p = paletteOf(context);
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 2,
          ),
          leading: Icon(icon, color: p.textSecondary, size: 20),
          minLeadingWidth: 24,
          title: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w500,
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
                      fontSize: 13.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              if (tap != null)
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
        style: TextStyle(color: p.textPrimary, fontSize: 15),
        decoration: InputDecoration(
          prefixIcon: Icon(
            Icons.search_rounded,
            color: p.textSecondary,
            size: 20,
          ),
          hintText: hint,
          hintStyle: TextStyle(color: p.textTertiary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
        onChanged: onChanged,
      ),
      radius: 14,
    );
  },
);

Widget primary(String text, VoidCallback? onTap) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: PressScale(
        scale: 0.98,
        haptic: onTap != null,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: onTap == null ? p.track : p.primaryBg,
            foregroundColor: onTap == null ? p.textTertiary : p.primaryFg,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
        child: Container(
          width: 72,
          height: 72,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: p.elevated,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.border, width: 1),
            boxShadow: [
              BoxShadow(
                color: p.shadow,
                blurRadius: 12,
                offset: const Offset(0, 4),
                spreadRadius: -3,
              ),
              BoxShadow(
                color: p.shadow.withValues(alpha: p.shadow.a * 0.65),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Container(
            decoration: BoxDecoration(
              color: p.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.divider, width: 1),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: p.textPrimary, size: 28),
          ),
        ),
      ),
    );
  },
);
