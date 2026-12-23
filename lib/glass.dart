import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'motion.dart';

const mint = Color(0xffe8f2ff),
    ink = Color(0xff007aff),
    green = Color(0xff007aff),
    muted = Color(0xff6e6e73),
    headingInk = Color(0xff1c1c1e);
bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

Color stageColor(String name) {
  if (name.startsWith('面试')) return const Color(0xff007aff);
  if (name.startsWith('Offer')) return const Color(0xff34c759);
  if (name.startsWith('笔试')) return const Color(0xff5856d6);
  if (name.startsWith('待投递')) return const Color(0xffff9500);
  if (name.startsWith('已投递')) return const Color(0xff8e8e93);
  if (name.startsWith('已结束')) return const Color(0xffaeaeb2);
  return ink;
}

class Surface extends StatelessWidget {
  final Widget child;
  const Surface(this.child, {super.key});
  @override
  Widget build(BuildContext context) {
    final isDark = dark(context);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xff090b0f) : const Color(0xfff2f2f7),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Top-right ultra-soft cool sky-silver glow
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.88, -0.82),
                      radius: 1.05,
                      colors: isDark
                          ? [
                              const Color(0xff0a84ff).withValues(alpha: 0.16),
                              Colors.transparent,
                            ]
                          : [
                              const Color(0xffd9e8ff).withValues(alpha: 0.65),
                              const Color(0xffeaf2ff).withValues(alpha: 0.22),
                              Colors.transparent,
                            ],
                    ),
                  ),
                ),
                // Top-left subtle crystal lavender-silver glow
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.92, -0.42),
                      radius: 0.95,
                      colors: isDark
                          ? [
                              const Color(0xff5e5ce6).withValues(alpha: 0.12),
                              Colors.transparent,
                            ]
                          : [
                              const Color(0xffe6e5ff).withValues(alpha: 0.42),
                              Colors.transparent,
                            ],
                    ),
                  ),
                ),
                // Bottom subtle cool-silver light for liquid glass refraction
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.45, 0.96),
                      radius: 0.95,
                      colors: isDark
                          ? [
                              const Color(0xff64d2ff).withValues(alpha: 0.08),
                              Colors.transparent,
                            ]
                          : [
                              const Color(0xffdce9ff).withValues(alpha: 0.48),
                              Colors.transparent,
                            ],
                    ),
                  ),
                ),
              ],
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

BoxDecoration glassDecoration(
  BuildContext context, {
  double radius = 22,
  Color? color,
  bool blur = false,
}) {
  final isDark = dark(context);
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    color: color,
    gradient: color != null
        ? null
        : LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [
                    const Color(0xff2c2c2e).withValues(alpha: 0.78),
                    const Color(0xff1c1c1e).withValues(alpha: 0.72),
                  ]
                : [
                    Colors.white.withValues(alpha: blur ? 0.78 : 0.84),
                    Colors.white.withValues(alpha: blur ? 0.58 : 0.68),
                  ],
          ),
    border: Border.all(
      color: isDark
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.white.withValues(alpha: 0.94),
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
    this.radius = 22,
    this.blur = false,
    this.color,
  });
  @override
  Widget build(BuildContext context) {
    final isDark = dark(context);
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
            color: (isDark ? Colors.black : const Color(0xff0f172a))
                .withValues(alpha: isDark ? 0.28 : 0.045),
            blurRadius: 20,
            offset: const Offset(0, 6),
            spreadRadius: -2,
          ),
          if (!isDark)
            BoxShadow(
              color: const Color(0xff0f172a).withValues(alpha: 0.02),
              blurRadius: 4,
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

class Logo extends StatelessWidget {
  final String name;
  const Logo(this.name, {super.key});
  @override
  Widget build(BuildContext context) {
    final key = const {
      '微信': 'wechat',
      '字节跳动': 'bytedance',
      '小米': 'xiaomi',
      '网易': 'netease',
    }[name];
    final isDark = dark(context);
    final fallbackColor = name == '云栖设计'
        ? const Color(0xffd4825e)
        : Colors.primaries[name.hashCode.abs() % Colors.primaries.length]
              .shade400;
    final letter = name.isEmpty ? '?' : name.characters.first;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: key != null
            ? (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white)
            : fallbackColor,
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : const Color(0xff0f172a).withValues(alpha: 0.05),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xff0f172a).withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: key != null
          ? Padding(
              padding: EdgeInsets.all(name == '小米' ? 0 : 6),
              child: SvgPicture.asset('assets/icons/$key.svg'),
            )
          : Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(fallbackColor, Colors.white, 0.18)!,
                    fallbackColor,
                  ],
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                letter,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ),
    );
  }
}

Widget group(List<Widget> rows) => Builder(
  builder: (context) => Glass(
    Column(
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0)
            Divider(
              indent: 68,
              endIndent: 16,
              height: 1,
              thickness: 0.7,
              color: (dark(context) ? Colors.white : const Color(0xff0f172a))
                  .withValues(alpha: dark(context) ? 0.08 : 0.06),
            ),
          row,
        ],
      ],
    ),
    blur: true,
  ),
);
Widget section(
  String title, {
  VoidCallback? onTap,
  bool open = true,
  Color? dotColor,
}) => InkWell(
  borderRadius: BorderRadius.circular(12),
  onTap: onTap,
  child: Padding(
    padding: const EdgeInsets.fromLTRB(4, 22, 6, 10),
    child: Row(
      children: [
        CircleAvatar(
          radius: 4.5,
          backgroundColor: dotColor ?? stageColor(title),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
        ),
        if (onTap != null)
          AnimatedRotation(
            turns: open ? 0 : 0.5,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: const Icon(Icons.keyboard_arrow_up, color: muted),
          ),
      ],
    ),
  ),
);
Widget heading(String title, {String? subtitle, Widget? action}) => Builder(
  builder: (context) {
    final isDark = dark(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 16, 2, 16),
      child: Row(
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
                    letterSpacing: -.6,
                    color: isDark ? Colors.white : headingInk,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white60 : muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (action != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 144),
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
}) => Builder(
  builder: (context) {
    final isDark = dark(context);
    return PressScale(
      scale: 0.95,
      haptic: true,
      child: Glass(
        TextButton(
          onPressed: tap,
          style: TextButton.styleFrom(
            foregroundColor: selected
                ? (isDark ? const Color(0xff0a84ff) : ink)
                : (isDark ? Colors.white70 : const Color(0xff3a3a3c)),
            minimumSize: const Size(52, 38),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: 2),
                Icon(icon, size: 18),
              ],
            ],
          ),
        ),
        radius: 40,
        blur: true,
        color: selected
            ? (isDark
                  ? Colors.white.withValues(alpha: 0.18)
                  : Colors.white.withValues(alpha: 0.95))
            : null,
      ),
    );
  },
);
Widget back() => const Align(
  alignment: Alignment.centerLeft,
  child: PressScale(scale: 0.93, child: Glass(BackButton(), radius: 30)),
);
Future<String?> choose(
  BuildContext c,
  String title,
  List<String> values,
  String current,
) => showModalBottomSheet<String>(
  context: c,
  showDragHandle: true,
  builder: (context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      children: [
        ListTile(
          title: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        for (final v in values)
          ListTile(
            title: Text(v),
            trailing: v == current ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(context, v),
          ),
      ],
    ),
  ),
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
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('取消')),
        TextButton(
          onPressed: () => Navigator.pop(c, value.trim()),
          child: const Text('保存'),
        ),
      ],
    ),
  );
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

Widget identity(String name, String role, String city) => group([
  ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
    leading: Logo(name),
    title: Text(
      name,
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
    ),
    subtitle: Text([role, city].where((s) => s.isNotEmpty).join(' · ')),
  ),
]);

const gap = SizedBox(height: 16);
Future<T?> pushPage<T>(BuildContext c, Widget page) =>
    Navigator.of(c).push<T>(sharedAxisRoute<T>(page));
void notice(BuildContext c, String msg) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(msg)));
Widget setting(IconData icon, String label, String value, VoidCallback? tap) =>
    ListTile(
      leading: Icon(icon, color: green),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: Text(value, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          if (tap != null) const Icon(Icons.chevron_right, size: 20),
        ],
      ),
      onTap: tap,
    );
Widget findBox(String hint, ValueChanged<String> onChanged) => Glass(
  TextField(
    decoration: InputDecoration(
      prefixIcon: const Icon(Icons.search),
      hintText: hint,
      border: InputBorder.none,
    ),
    onChanged: onChanged,
  ),
  radius: 40,
  blur: true,
);
Widget primary(String text, VoidCallback? onTap) => Padding(
  padding: const EdgeInsets.only(top: 22),
  child: PressScale(
    scale: 0.97,
    haptic: onTap != null,
    child: Glass(
      FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: ink,
          minimumSize: const Size.fromHeight(54),
        ),
        child: Text(text),
      ),
      color: onTap == null ? Colors.grey.shade300 : mint.withValues(alpha: .89),
      blur: true,
      radius: 38,
    ),
  ),
);
Widget heroArt(IconData icon) => SizedBox(
  height: 182,
  child: Center(
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (final i in [2, 1, 0])
          Transform.translate(
            offset: Offset(i * 21 - 21, 15 - i * 16),
            child: Transform.rotate(
              angle: -.15,
              child:
                  Glass(
                        SizedBox(
                          width: 124,
                          height: 96,
                          child: i == 0
                              ? Icon(
                                  icon,
                                  color: ink,
                                  size: 52,
                                )
                              : null,
                        ),
                        color: [
                          const Color(0xcceef5ff),
                          const Color(0x99dceaff),
                          const Color(0x88e6e4ff),
                        ][i],
                        radius: 24,
                        blur: true,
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
                        begin: 0.18,
                        end: 0,
                        duration: 380.ms,
                        curve: Curves.easeOutCubic,
                      )
                      .then()
                      .shimmer(
                        delay: i == 0 ? 120.ms : 0.ms,
                        duration: i == 0 ? 750.ms : 0.ms,
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
            ),
          ),
      ],
    ),
  ),
);
