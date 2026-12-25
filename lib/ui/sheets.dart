import 'package:animations/animations.dart';
import 'package:material_ui/material_ui.dart';

import '../haptics.dart';
import '../motion.dart';
import 'palette.dart';
import 'surfaces.dart';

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

Future<AppThemeMode?> pickThemeMode(
  BuildContext context,
  AppThemeMode current,
) => showModalBottomSheet<AppThemeMode>(
  context: context,
  showDragHandle: true,
  builder: (ctx) {
    final p = paletteOf(ctx);
    const options = [
      (AppThemeMode.light, AppPalette.light, '简约通透'),
      (AppThemeMode.cream, AppPalette.cream, '温和护眼'),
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
                                color: preview.primaryBg,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  color: preview.textPrimary.withValues(
                                    alpha: 0.72,
                                  ),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          spacing: 5,
                          children: [
                            Container(
                              width: 28,
                              height: 6,
                              decoration: BoxDecoration(
                                color: preview.track,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            Container(
                              width: 18,
                              height: 6,
                              decoration: BoxDecoration(
                                color: preview.accent.withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ],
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
  int currentArgb, {
  bool showReset = false,
  VoidCallback? onReset,
}) => showModalBottomSheet<int>(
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
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Color(selected),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.32),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(selected).withValues(alpha: 0.42),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                          spreadRadius: -2,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.business_rounded,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 14),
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
                  if (showReset && onReset != null)
                    TextButton(
                      onPressed: () {
                        Haptics.tick();
                        onReset();
                        Navigator.pop(ctx);
                      },
                      child: const Text('恢复默认'),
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
                      scale: 0.88,
                      haptic: true,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => selected = argb),
                        child: AnimatedScale(
                          scale: selected == argb ? 1.12 : 1.0,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutBack,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(argb),
                              border: Border.all(
                                color: selected == argb
                                    ? p.textPrimary
                                    : Colors.white.withValues(alpha: 0.6),
                                width: selected == argb ? 2.2 : 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Color(argb).withValues(
                                    alpha: selected == argb ? 0.45 : 0.22,
                                  ),
                                  blurRadius: selected == argb ? 10 : 4,
                                  offset: const Offset(0, 3),
                                ),
                              ],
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

Future<String?> pickBrandIcon(
  BuildContext context, {
  required String companyName,
  required String currentIcon,
  Color? previewColor,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (ctx) {
    final p = paletteOf(ctx);
    final activeKey = currentIcon.isEmpty ? defaultLogoIconKey : currentIcon;
    final items = <(String, String)>[
      (defaultLogoIconKey, '默认图标'),
      for (final name in brandIconOptions) (name, name),
    ];
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '选择岗位图标',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '默认使用公司图标，也可切换为内置平台或大厂图标',
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.86,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final (key, label) = items[index];
                  final selected = key == activeKey;
                  final isDefault = key == defaultLogoIconKey;
                  return PressScale(
                    scale: 0.94,
                    haptic: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.pop(ctx, key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? p.accentSoft : p.cardTop,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected ? p.accent : p.border,
                            width: selected ? 1.6 : 0.9,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Logo(
                              companyName.isEmpty ? '默认公司' : companyName,
                              source: isDefault ? '' : key,
                              colorOverride: isDefault ? previewColor : null,
                              size: 40,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected ? p.accentInk : p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  },
);
