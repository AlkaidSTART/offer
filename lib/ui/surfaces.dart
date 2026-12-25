import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../model.dart';
import 'palette.dart';

/// Unified minimalist page surface with a single calm background across every page.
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
  double radius = 18,
  Color? color,
  bool blur = false,
  Color? borderColor,
}) {
  final p = paletteOf(context);
  final isSolidPrimary = color != null && color == p.primaryBg;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    color: color ?? (blur ? p.cardTop.withValues(alpha: 0.90) : p.cardTop),
    border: Border.all(
      color: borderColor ?? (isSolidPrimary ? Colors.transparent : p.border),
      width: 1.0,
    ),
  );
}

class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final bool blur;
  final Color? color;
  final Color? borderColor;
  final Color? glowColor;
  const Glass(
    this.child, {
    super.key,
    this.radius = 18,
    this.blur = false,
    this.color,
    this.borderColor,
    this.glowColor,
  });
  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    final box = DecoratedBox(
      decoration: glassDecoration(
        context,
        radius: radius,
        color: color,
        blur: blur,
        borderColor: borderColor,
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: p.shadow,
            blurRadius: 10,
            offset: const Offset(0, 3),
            spreadRadius: -3,
          ),
          BoxShadow(
            color: p.shadow.withValues(alpha: p.shadow.a * 0.5),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: blur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: box,
              )
            : box,
      ),
    );
  }
}

/// Signature minimalist neutral squircle icon container.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final double size;
  final double iconSize;
  final double radius;
  final Color? color;
  final Color? backgroundColor;

  const IconBadge(
    this.icon, {
    super.key,
    this.size = 36,
    this.iconSize = 19,
    this.radius = 12,
    this.color,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = paletteOf(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? p.track,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: iconSize, color: color ?? p.textPrimary),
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
    final customColor = ref.watch(
      settings.select((opts) {
        final savedColors = opts['companyColors'];
        if (savedColors is Map) {
          final raw = savedColors[name];
          if (raw is int) return raw;
          if (raw is num) return raw.toInt();
        }
        return null;
      }),
    );
    final hasCustomColor = colorOverride != null || customColor != null;
    final key = hasCustomColor
        ? null
        : const {
            '微信': 'wechat',
            '字节跳动': 'bytedance',
            '小米': 'xiaomi',
            '网易': 'netease',
          }[name];
    final p = paletteOf(context);
    final avatarColor =
        colorOverride ??
        (customColor != null
            ? Color(customColor)
            : Color(companyPalette[name.hashCode.abs() % companyPalette.length]));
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
  const StatusBadge(
    this.label, {
    required this.color,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final inkColor = legibleInkOf(color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.24), width: 0.75),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 11.5,
          color: inkColor,
          height: 1.1,
          letterSpacing: 0.1,
        ),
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
