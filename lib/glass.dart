import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'motion.dart';

const mint = Color(0xffeaf1ff),
    ink = Color(0xff2563eb),
    green = Color(0xff2563eb),
    muted = Color(0xff64748b),
    headingInk = Color(0xff0f172a);
bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

Color stageColor(String name) {
  if (name.startsWith('面试')) return const Color(0xff2563eb);
  if (name.startsWith('Offer')) return const Color(0xff10b981);
  if (name.startsWith('笔试')) return const Color(0xff7c3aed);
  if (name.startsWith('待投递')) return const Color(0xfff59e0b);
  if (name.startsWith('已投递')) return const Color(0xff94a3b8);
  if (name.startsWith('已结束')) return const Color(0xffcbd5e1);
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
              color: isDark ? const Color(0xff0b0d14) : const Color(0xfff8f9fc),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Top-right warm daylight peach glow for optimism & warmth
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.90, -0.78),
                      radius: 1.05,
                      colors: isDark
                          ? [
                              const Color(0xfff59e0b).withValues(alpha: 0.10),
                              Colors.transparent,
                            ]
                          : [
                              const Color(0xffffe4cc).withValues(alpha: 0.62),
                              const Color(0xfffff2e6).withValues(alpha: 0.24),
                              Colors.transparent,
                            ],
                    ),
                  ),
                ),
                // Top-left clear morning sky-blue glow matching brand accent
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.88, -0.52),
                      radius: 1.0,
                      colors: isDark
                          ? [
                              const Color(0xff3b82f6).withValues(alpha: 0.16),
                              Colors.transparent,
                            ]
                          : [
                              const Color(0xffd4e6ff).withValues(alpha: 0.62),
                              const Color(0xffedf4ff).withValues(alpha: 0.20),
                              Colors.transparent,
                            ],
                    ),
                  ),
                ),
                // Bottom-right soft lilac-mist glow refracting through tab bar
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.55, 0.94),
                      radius: 0.98,
                      colors: isDark
                          ? [
                              const Color(0xff7c3aed).withValues(alpha: 0.12),
                              Colors.transparent,
                            ]
                          : [
                              const Color(0xffe7deff).withValues(alpha: 0.48),
                              const Color(0xfff2eeff).withValues(alpha: 0.18),
                              Colors.transparent,
                            ],
                    ),
                  ),
                ),
                // Bottom-left faint warm rose-sand kiss to balance cool lilac
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.75, 0.85),
                      radius: 0.85,
                      colors: isDark
                          ? [
                              const Color(0xffec4899).withValues(alpha: 0.06),
                              Colors.transparent,
                            ]
                          : [
                              const Color(0xffffe6ec).withValues(alpha: 0.34),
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
      child: selected
          ? DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [const Color(0xff3b82f6), const Color(0xff2563eb)]
                      : [const Color(0xff2563eb), const Color(0xff3b82f6)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xff2563eb)
                        .withValues(alpha: isDark ? 0.32 : 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: TextButton(
                onPressed: tap,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  minimumSize: const Size(52, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: const StadiumBorder(),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                    if (icon != null) ...[
                      const SizedBox(width: 2),
                      Icon(icon, size: 17),
                    ],
                  ],
                ),
              ),
            )
          : Glass(
              TextButton(
                onPressed: tap,
                style: TextButton.styleFrom(
                  foregroundColor:
                      isDark ? Colors.white70 : const Color(0xff334155),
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
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (icon != null) ...[
                      const SizedBox(width: 2),
                      Icon(icon, size: 17),
                    ],
                  ],
                ),
              ),
              radius: 40,
              blur: true,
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
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(38),
        gradient: onTap == null
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xff2563eb), Color(0xff3b82f6)],
              ),
        color: onTap == null ? Colors.grey.shade300 : null,
        boxShadow: onTap == null
            ? null
            : [
                BoxShadow(
                  color: const Color(0xff2563eb).withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                  spreadRadius: -3,
                ),
              ],
      ),
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          shape: const StadiumBorder(),
        ),
        child: Text(text),
      ),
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
                          const Color(0xd6eef4ff),
                          const Color(0xa6ffebd9),
                          const Color(0x99ebe3ff),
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
