import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../motion.dart';
import 'palette.dart';
import 'surfaces.dart';

Widget group(List<Widget> rows) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    return Glass(
      Column(
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0)
              Divider(
                indent: 64,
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
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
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
              IosDisclosureChevron(
                open: open,
                color: p.textTertiary,
                size: 19,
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
              constraints: const BoxConstraints(maxWidth: 184),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: action,
              ),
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
      scale: 0.95,
      haptic: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: bg,
          border: Border.all(color: border, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: p.shadow.withValues(alpha: selected ? 0.12 : 0.05),
              blurRadius: selected ? 8 : 4,
              offset: const Offset(0, 2),
              spreadRadius: -1,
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
                      color: selected
                          ? dotColor.withValues(alpha: 0.95)
                          : dotColor,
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

/// Virtualized sliver-backed equivalent of [PageBody] for potentially long lists.
class SliverPageBody extends StatelessWidget {
  final String title;
  final List<Widget> slivers;
  final Widget? action;
  final String? subtitle;
  final double cacheExtent;

  const SliverPageBody(
    this.title,
    this.slivers, {
    this.action,
    this.subtitle,
    this.cacheExtent = 480,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Surface(
    CustomScrollView(
      scrollCacheExtent: ScrollCacheExtent.pixels(cacheExtent),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 40),
          sliver: SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    back(),
                    heading(
                      title,
                      action: action,
                      subtitle: subtitle,
                    ).enter(index: 0),
                  ],
                ),
              ),
              ...slivers,
            ],
          ),
        ),
      ],
    ),
  );
}

class _InsetTopDividerPainter extends CustomPainter {
  final Color color;
  final double indent;
  final double endIndent;

  const _InsetTopDividerPainter({
    required this.color,
    required this.indent,
    required this.endIndent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.6;
    canvas.drawLine(
      Offset(indent, 0.3),
      Offset((size.width - endIndent).clamp(indent, size.width), 0.3),
      paint,
    );
  }

  @override
  bool shouldRepaint(_InsetTopDividerPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.indent != indent ||
      oldDelegate.endIndent != endIndent;
}

/// Virtualized glass-card sliver list with optional O(1) fixed-extent layout
/// via [prototypeItem] and hairline row dividers.
Widget virtualGlassSliver({
  required BuildContext context,
  required int itemCount,
  required NullableIndexedWidgetBuilder itemBuilder,
  Widget? prototypeItem,
  double dividerIndent = 64,
  double dividerEndIndent = 16,
  Key? key,
}) {
  final dividerColor = paletteOf(context).divider;
  final dividerPainter = _InsetTopDividerPainter(
    color: dividerColor,
    indent: dividerIndent,
    endIndent: dividerEndIndent,
  );
  Widget buildRow(BuildContext context, int index) {
    final child = itemBuilder(context, index);
    if (child == null) return const SizedBox.shrink();
    final row = Material(type: MaterialType.transparency, child: child);
    if (index == 0) return row;
    return CustomPaint(foregroundPainter: dividerPainter, child: row);
  }

  final Widget sliver;
  if (prototypeItem != null) {
    sliver = SliverPrototypeExtentList.builder(
      prototypeItem: Material(
        type: MaterialType.transparency,
        child: prototypeItem,
      ),
      itemCount: itemCount,
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      itemBuilder: buildRow,
    );
  } else {
    sliver = SliverList.builder(
      itemCount: itemCount,
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      itemBuilder: (context, index) {
        final child = itemBuilder(context, index);
        if (child == null) return null;
        return Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (index > 0)
                Divider(
                  indent: dividerIndent,
                  endIndent: dividerEndIndent,
                  height: 0.6,
                  thickness: 0.6,
                  color: dividerColor,
                ),
              child,
            ],
          ),
        );
      },
    );
  }

  return DecoratedSliver(
    key: key,
    decoration: glassDecoration(context),
    sliver: sliver,
  );
}

Widget identity(
  String name,
  String role,
  String city, {
  String? source,
  VoidCallback? onAvatarTap,
  Widget? trailing,
}) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    final avatar = onAvatarTap == null
        ? Logo(name, source: source, size: 46)
        : GestureDetector(
            onTap: () {
              Haptics.tap();
              onAvatarTap();
            },
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Logo(name, source: source, size: 46),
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

const gap = SizedBox(height: 16);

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

Widget setting(
  IconData icon,
  String label,
  String value,
  VoidCallback? tap, {
  Color? iconColor,
  String? subtitle,
}) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: IconBadge(icon, size: 36, iconSize: 18, radius: 11),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14.5,
          color: p.textPrimary,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: p.textSecondary),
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
      radius: 18,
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

Widget heroArt(IconData icon, {Color? accent}) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26),
      child: Center(
        child: Container(
          width: 74,
          height: 74,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: p.elevated,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: p.border, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: p.shadow,
                blurRadius: 14,
                offset: const Offset(0, 5),
                spreadRadius: -3,
              ),
            ],
          ),
          child: Container(
            decoration: BoxDecoration(
              color: p.track,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: p.textPrimary, size: 28),
          ),
        ),
      ),
    );
  },
);
