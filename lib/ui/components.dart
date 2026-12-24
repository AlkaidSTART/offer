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
    final tint = dotColor;
    final bg = selected
        ? (tint != null ? tint.withValues(alpha: 0.26) : p.pillSelectedBg)
        : p.pillBg;
    final fg = selected
        ? (tint != null ? legibleInkOf(tint) : p.pillSelectedFg)
        : p.pillFg;
    final border = selected
        ? (tint != null
              ? tint.withValues(alpha: 0.55)
              : p.dopamineBlue.withValues(alpha: 0.45))
        : p.pillBorder;
    return PressScale(
      scale: 0.95,
      haptic: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          color: bg,
          border: Border.all(color: border, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: (selected && tint != null ? tint : p.shadow).withValues(
                alpha: selected ? 0.16 : 0.04,
              ),
              blurRadius: selected ? 8 : 2,
              offset: const Offset(0, 2),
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
                borderRadius: BorderRadius.circular(11),
              ),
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

Widget setting(
  IconData icon,
  String label,
  String value,
  VoidCallback? tap, {
  Color? iconColor,
}) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    final leadingWidget = iconColor == null
        ? Icon(icon, color: p.textSecondary, size: 20)
        : Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: legibleInkOf(iconColor), size: 17),
          );
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: leadingWidget,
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

Widget heroArt(IconData icon, {Color? accent}) => Builder(
  builder: (context) {
    final p = paletteOf(context);
    final tint = accent ?? p.dopamineLavender;
    final inkColor = legibleInkOf(tint);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26),
      child: Center(
        child: Container(
          width: 78,
          height: 78,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [p.elevated, tint.withValues(alpha: 0.16)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: tint.withValues(alpha: 0.35), width: 1.1),
            boxShadow: [
              BoxShadow(
                color: tint.withValues(alpha: 0.28),
                blurRadius: 20,
                offset: const Offset(0, 8),
                spreadRadius: -4,
              ),
              BoxShadow(
                color: p.shadow,
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Container(
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.20),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.65),
                width: 1,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: inkColor, size: 30),
          ),
        ),
      ),
    );
  },
);
