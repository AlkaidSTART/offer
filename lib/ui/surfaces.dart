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

typedef _BrandAsset = ({String asset, bool fullBleed});

/// Explicit marker stored in `Application.info['icon']` when the user chooses
/// the built-in default company icon (`Icons.business_rounded`).
const defaultLogoIconKey = 'default';

/// Ordered list of selectable built-in brand icons for the icon picker.
const brandIconOptions = <String>[
  'BOSS 直聘',
  '牛客',
  '猎聘',
  '智联招聘',
  '国家大学生就业平台',
  '字节跳动',
  '微信',
  '腾讯',
  '美团',
  '百度',
  '小米',
  '网易',
];

const _brandAssets = <String, _BrandAsset>{
  '微信': (asset: 'assets/icons/wechat.svg', fullBleed: false),
  '字节跳动': (asset: 'assets/icons/bytedance.svg', fullBleed: false),
  '腾讯': (asset: 'assets/icons/tencent.svg', fullBleed: false),
  '美团': (asset: 'assets/icons/meituan.svg', fullBleed: true),
  '百度': (asset: 'assets/icons/baidu.svg', fullBleed: false),
  '小米': (asset: 'assets/icons/xiaomi.svg', fullBleed: true),
  '网易': (asset: 'assets/icons/netease.svg', fullBleed: false),
  'BOSS 直聘': (asset: 'assets/icons/boss.png', fullBleed: true),
  'BOSS直聘': (asset: 'assets/icons/boss.png', fullBleed: true),
  '猎聘': (asset: 'assets/icons/liepin.png', fullBleed: true),
  '智联招聘': (asset: 'assets/icons/zhaopin.png', fullBleed: true),
  '牛客': (asset: 'assets/icons/nowcoder.png', fullBleed: true),
  '牛客网': (asset: 'assets/icons/nowcoder.png', fullBleed: true),
  '国家大学生就业平台': (asset: 'assets/icons/ncss.svg', fullBleed: false),
};

/// Returns the canonical brand name matched by [raw], or `null` if none matches.
String? resolveBrandName(String raw) {
  final s = raw.trim();
  if (s.isEmpty || s == defaultLogoIconKey) return null;
  if (_brandAssets.containsKey(s)) {
    if (s == 'BOSS直聘') return 'BOSS 直聘';
    if (s == '牛客网') return '牛客';
    return s;
  }
  final lower = s.toLowerCase();
  if (lower.contains('boss') || lower.contains('zhipin') || s.contains('直聘')) {
    return 'BOSS 直聘';
  }
  if (lower.contains('nowcoder') || s.contains('牛客')) {
    return '牛客';
  }
  if (lower.contains('liepin') || s.contains('猎聘')) {
    return '猎聘';
  }
  if (lower.contains('zhaopin') || s.contains('智联')) {
    return '智联招聘';
  }
  if (lower.contains('ncss') || s.contains('国家大学生就业') || s.contains('24365')) {
    return '国家大学生就业平台';
  }
  if (lower.contains('bytedance') || s.contains('字节')) {
    return '字节跳动';
  }
  if (lower.contains('wechat') || s.contains('微信')) {
    return '微信';
  }
  if (lower.contains('tencent') || s.contains('腾讯')) {
    return '腾讯';
  }
  if (lower.contains('meituan') || s.contains('美团')) {
    return '美团';
  }
  if (lower.contains('baidu') || s.contains('百度')) {
    return '百度';
  }
  if (lower.contains('xiaomi') || s.contains('小米')) {
    return '小米';
  }
  if (lower.contains('netease') || s.contains('网易')) {
    return '网易';
  }
  return null;
}

_BrandAsset? _resolveBrand(String raw) {
  final name = resolveBrandName(raw);
  return name == null ? null : _brandAssets[name];
}

/// Resolves the effective icon source string for an [Application].
/// Respects an explicit user icon selection (`info['icon']`) before falling
/// back to the submission channel (`info['channel']`).
String logoSourceFor(Application a) {
  final customIcon = (a.info['icon'] ?? '').trim();
  if (customIcon == defaultLogoIconKey) return '';
  if (customIcon.isNotEmpty) return customIcon;
  return a.info['channel'] ?? '';
}

class Logo extends ConsumerWidget {
  final String name;
  final String? source;
  final Color? colorOverride;
  final double size;
  const Logo(
    this.name, {
    this.source,
    this.colorOverride,
    this.size = 42,
    super.key,
  });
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
    final brand = hasCustomColor ? null : _resolveBrand(source ?? name);
    final p = paletteOf(context);
    final avatarColor =
        colorOverride ??
        (customColor != null
            ? Color(customColor)
            : Color(companyPalette[name.hashCode.abs() % companyPalette.length]));
    final radius = size * 0.27;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodePx = (size * dpr).round().clamp(32, 256);
    Widget buildBrandChild(_BrandAsset item) {
      final child = item.asset.endsWith('.svg')
          ? SvgPicture.asset(
              item.asset,
              fit: item.fullBleed ? BoxFit.cover : BoxFit.contain,
            )
          : Image.asset(
              item.asset,
              fit: BoxFit.cover,
              cacheWidth: decodePx,
              cacheHeight: decodePx,
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
            );
      return item.fullBleed
          ? child
          : Padding(padding: EdgeInsets.all(size * 0.14), child: child);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: brand != null ? Colors.white : avatarColor,
        border: Border.all(
          color: brand != null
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
      child: brand != null
          ? buildBrandChild(brand)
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
