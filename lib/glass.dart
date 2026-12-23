import 'dart:ui';

import 'package:animations/animations.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'motion.dart';

const mint = Color(0xffc8f1e7),
    ink = Color(0xff205650),
    green = Color(0xff246349);
bool dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

class Surface extends StatelessWidget {
  final Widget child;
  const Surface(this.child, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      fit: StackFit.expand,
      children: [
        if (!dark(context))
          SvgPicture.asset('assets/ribbon.svg', fit: BoxFit.fill),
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

BoxDecoration glassDecoration(
  BuildContext context, {
  double radius = 22,
  Color? color,
  bool blur = false,
}) => BoxDecoration(
  borderRadius: BorderRadius.circular(radius),
  color:
      color ??
      (dark(context)
          ? const Color(0xee232d2b)
          : Colors.white.withValues(alpha: blur ? 0.61 : 0.49)),
  border: Border.all(
    color: dark(context) ? Colors.white12 : Colors.white.withValues(alpha: .92),
    width: 1.3,
  ),
);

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
            color: Colors.black.withValues(alpha: .045),
            blurRadius: 19,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: blur
            ? BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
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
    return SizedBox.square(
      dimension: 42,
      child: key != null
          ? SvgPicture.asset('assets/icons/$key.svg')
          : DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: name == '云栖设计'
                    ? const Color(0xffd27e59)
                    : Colors
                          .primaries[name.hashCode % Colors.primaries.length]
                          .shade300,
              ),
            ),
    );
  }
}

Widget group(List<Widget> rows) => Glass(
  Column(
    children: [
      for (final (index, row) in rows.indexed) ...[
        if (index > 0) const Divider(indent: 14, endIndent: 14, height: 1),
        row,
      ],
    ],
  ),
);
Widget section(String title, {VoidCallback? onTap, bool open = true}) =>
    InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 6, 10),
        child: Row(
          children: [
            const CircleAvatar(radius: 5, backgroundColor: Color(0xff85b359)),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (onTap != null)
              AnimatedRotation(
                turns: open ? 0 : 0.5,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: const Icon(Icons.keyboard_arrow_up),
              ),
          ],
        ),
      ),
    );
Widget heading(String title, {String? subtitle, Widget? action}) => Padding(
  padding: const EdgeInsets.fromLTRB(6, 16, 2, 17),
  child: Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 31,
                fontWeight: FontWeight.w800,
                letterSpacing: -.6,
              ),
            ),
            if (subtitle != null)
              Text(subtitle, style: const TextStyle(fontSize: 15)),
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
Widget pill(
  String label,
  VoidCallback tap, {
  bool selected = false,
  IconData? icon,
}) => PressScale(
  scale: 0.95,
  haptic: true,
  child: Glass(
    TextButton(
      onPressed: tap,
      style: TextButton.styleFrom(
        foregroundColor: selected ? ink : null,
        minimumSize: const Size(52, 40),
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
                fontSize: 15,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ),
          if (icon != null) Icon(icon, size: 19),
        ],
      ),
    ),
    radius: 40,
    color: selected ? mint : null,
  ),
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
      leading: Icon(icon, color: const Color(0xff468472)),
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
                                  color: const Color(0xff429c83),
                                  size: 52,
                                )
                              : null,
                        ),
                        color: [
                          const Color(0xc5c2f5e7),
                          const Color(0x99acf1ed),
                          const Color(0x998bd2ef),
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
