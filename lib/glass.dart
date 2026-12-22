import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
          child: Center(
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
    final box = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color:
            color ??
            (dark(context)
                ? const Color(0xee232d2b)
                : Colors.white.withValues(alpha: blur ? 0.61 : 0.49)),
        border: Border.all(
          color: dark(context)
              ? Colors.white12
              : Colors.white.withValues(alpha: .92),
          width: 1.3,
        ),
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
              Icon(open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down),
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
      ?action,
    ],
  ),
);
Widget pill(
  String label,
  VoidCallback tap, {
  bool selected = false,
  IconData? icon,
}) => Glass(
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
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
        if (icon != null) Icon(icon, size: 19),
      ],
    ),
  ),
  radius: 40,
  color: selected ? mint : null,
);
Widget back() => const Align(
  alignment: Alignment.centerLeft,
  child: Glass(BackButton(), radius: 30),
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
