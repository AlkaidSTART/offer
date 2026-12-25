import 'package:material_ui/material_ui.dart';

// Quiet monochrome light and warm-white design tokens.
// Prefer `paletteOf(context)` everywhere in widgets.
const mint = Color(0xfffafafa),
    ink = Color(0xff1c1c1c),
    green = Color(0xff4a4a4a),
    muted = Color(0xff707070),
    headingInk = Color(0xff1c1c1c);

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
  // 05 · 多巴胺低饱和 accent palette (base + deep legible ink + soft wash)
  final Color dopamineRose;
  final Color dopamineRoseInk;
  final Color dopamineRoseSoft;
  final Color dopamineBlue;
  final Color dopamineBlueInk;
  final Color dopamineBlueSoft;
  final Color dopamineSage;
  final Color dopamineSageInk;
  final Color dopamineSageSoft;
  final Color dopamineButter;
  final Color dopamineButterInk;
  final Color dopamineButterSoft;
  final Color dopamineLavender;
  final Color dopamineLavenderInk;
  final Color dopamineLavenderSoft;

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
    required this.dopamineRose,
    required this.dopamineRoseInk,
    required this.dopamineRoseSoft,
    required this.dopamineBlue,
    required this.dopamineBlueInk,
    required this.dopamineBlueSoft,
    required this.dopamineSage,
    required this.dopamineSageInk,
    required this.dopamineSageSoft,
    required this.dopamineButter,
    required this.dopamineButterInk,
    required this.dopamineButterSoft,
    required this.dopamineLavender,
    required this.dopamineLavenderInk,
    required this.dopamineLavenderSoft,
  });

  // 纯白 · 纯净雪白 (Pure Snow White, zero tint)
  static const light = AppPalette(
    mode: AppThemeMode.light,
    bg: Color(0xfffafafa),
    ambientTop: Color(0x00000000),
    ambientBottom: Color(0x00000000),
    cardTop: Color(0xffffffff),
    cardBottom: Color(0xffffffff),
    glassRimTop: Color(0xffffffff),
    glassRimBottom: Color(0x0a000000),
    glassHighlight: Color(0x80ffffff),
    elevated: Color(0xffffffff),
    border: Color(0x14000000),
    divider: Color(0x0f000000),
    shadow: Color(0x0a000000),
    textPrimary: Color(0xff1c1c1c),
    textSecondary: Color(0xff707070),
    textTertiary: Color(0xff999999),
    accent: Color(0xff4a6fa5),
    accentSoft: Color(0xffedf2f8),
    accentInk: Color(0xff355585),
    primaryBg: Color(0xff1c1c1c),
    primaryFg: Color(0xffffffff),
    pillSelectedBg: Color(0xff1c1c1c),
    pillSelectedFg: Color(0xffffffff),
    pillBg: Color(0xffffffff),
    pillBorder: Color(0x16000000),
    pillFg: Color(0xff525252),
    track: Color(0xfff2f2f2),
    navTop: Color(0x00ffffff),
    navBottom: Color(0x00ffffff),
    navBorder: Color(0x14000000),
    navIndicatorTop: Color(0x59ffffff),
    navIndicatorBottom: Color(0x33ffffff),
    navIndicatorBorder: Color(0x99ffffff),
    navActiveFg: Color(0xff1c1c1c),
    navInactiveFg: Color(0xff8a8a8a),
    stagePending: Color(0xffc97b84),
    stageApplied: Color(0xff5f81b3),
    stageWritten: Color(0xffb89347),
    stageInterview: Color(0xff7f6fa6),
    stageOffer: Color(0xff548c6b),
    stageOfferSoft: Color(0xffeff6f1),
    stageEnded: Color(0xff999999),
    warning: Color(0xff967022),
    warningSoft: Color(0xfffbf5e6),
    danger: Color(0xffc24652),
    dangerSoft: Color(0xfffcf0f1),
    success: Color(0xff3f6d52),
    dopamineRose: Color(0xffe8a5ac),
    dopamineRoseInk: Color(0xff9e4e58),
    dopamineRoseSoft: Color(0xfffdf2f3),
    dopamineBlue: Color(0xffa4bce0),
    dopamineBlueInk: Color(0xff45628f),
    dopamineBlueSoft: Color(0xfff0f5fc),
    dopamineSage: Color(0xffa8c9b4),
    dopamineSageInk: Color(0xff3f6d52),
    dopamineSageSoft: Color(0xffeff7f2),
    dopamineButter: Color(0xffebd295),
    dopamineButterInk: Color(0xff8c6b20),
    dopamineButterSoft: Color(0xfffdf8ea),
    dopamineLavender: Color(0xffb9a9d6),
    dopamineLavenderInk: Color(0xff624e8a),
    dopamineLavenderSoft: Color(0xfff4f1fa),
  );

  // 暖白 · 温和护眼 (Minimalist Warm Ivory)
  static const cream = AppPalette(
    mode: AppThemeMode.cream,
    bg: Color(0xfff5f2ec),
    ambientTop: Color(0x00000000),
    ambientBottom: Color(0x00000000),
    cardTop: Color(0xfffffefa),
    cardBottom: Color(0xfffffefa),
    glassRimTop: Color(0xfffffefa),
    glassRimBottom: Color(0x0826231e),
    glassHighlight: Color(0x80ffffff),
    elevated: Color(0xfffffefa),
    border: Color(0x1426231e),
    divider: Color(0x0e26231e),
    shadow: Color(0x0a262018),
    textPrimary: Color(0xff23211e),
    textSecondary: Color(0xff6f6b64),
    textTertiary: Color(0xff99948b),
    accent: Color(0xff5a7394),
    accentSoft: Color(0xffeff2f6),
    accentInk: Color(0xff425a7a),
    primaryBg: Color(0xff23211e),
    primaryFg: Color(0xfffffefa),
    pillSelectedBg: Color(0xff23211e),
    pillSelectedFg: Color(0xfffffefa),
    pillBg: Color(0xfffffefa),
    pillBorder: Color(0x1626231e),
    pillFg: Color(0xff5b5751),
    track: Color(0xffefece6),
    navTop: Color(0x00fffefa),
    navBottom: Color(0x00fffefa),
    navBorder: Color(0x1426231e),
    navIndicatorTop: Color(0x5efffefa),
    navIndicatorBottom: Color(0x38fffefa),
    navIndicatorBorder: Color(0x99fffefa),
    navActiveFg: Color(0xff23211e),
    navInactiveFg: Color(0xff8a857d),
    stagePending: Color(0xffc97b84),
    stageApplied: Color(0xff5f81b3),
    stageWritten: Color(0xffb89347),
    stageInterview: Color(0xff7f6fa6),
    stageOffer: Color(0xff548c6b),
    stageOfferSoft: Color(0xffeff5f0),
    stageEnded: Color(0xff9d9991),
    warning: Color(0xff967022),
    warningSoft: Color(0xfffbf4e3),
    danger: Color(0xffc24652),
    dangerSoft: Color(0xfffcf0f1),
    success: Color(0xff3f6d52),
    dopamineRose: Color(0xffe8a5ac),
    dopamineRoseInk: Color(0xff9e4e58),
    dopamineRoseSoft: Color(0xfffdf2f3),
    dopamineBlue: Color(0xffa4bce0),
    dopamineBlueInk: Color(0xff45628f),
    dopamineBlueSoft: Color(0xfff0f5fc),
    dopamineSage: Color(0xffa8c9b4),
    dopamineSageInk: Color(0xff3f6d52),
    dopamineSageSoft: Color(0xffeff7f2),
    dopamineButter: Color(0xffebd295),
    dopamineButterInk: Color(0xff8c6b20),
    dopamineButterSoft: Color(0xfffdf8ea),
    dopamineLavender: Color(0xffb9a9d6),
    dopamineLavenderInk: Color(0xff624e8a),
    dopamineLavenderSoft: Color(0xfff4f1fa),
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

// Rich, diverse multi-hue palette for company avatars (not shades of a single hue).
// Starts with the 5 signature low-saturation dopamine tones, followed by distinct complementary hues.
const companyPalette = [
  0xffe8a5ac, // 樱粉 Rose
  0xffa4bce0, // 雾蓝 Sky Blue
  0xffa8c9b4, // 鼠尾草绿 Sage
  0xffebd295, // 奶油黄 Butter
  0xffb9a9d6, // 丁香紫 Lavender
  0xfff0b29a, // 蜜桃橘 Coral Peach
  0xff8fc8c1, // 海盐青 Mint Teal
  0xff8fa5db, // 鸢尾靛 Periwinkle
  0xffc993b4, // 梅子粉 Mauve Berry
  0xffb8cc96, // 抹茶绿 Matcha Olive
  0xff93cbe0, // 晴空青 Sky Cyan
  0xffd89f8a, // 陶土杏 Terracotta
  0xff6f89b8, // 钴灰蓝 Slate Cobalt
  0xff2c2c34, // 黑曜石 Obsidian
];

const dopamineColors = [
  0xffe8a5ac, // Rose
  0xffa4bce0, // Blue
  0xffa8c9b4, // Sage
  0xffebd295, // Butter
  0xffb9a9d6, // Lavender
];

// Single custom status color palette (shared across settings & board cards).
const statusPalette = [
  0xffe8a5ac,
  0xffa4bce0,
  0xffa8c9b4,
  0xffebd295,
  0xffb9a9d6,
  0xfff0b29a,
  0xff8fc8c1,
  0xffc993b4,
  0xff6f89b8,
];

/// Compute a crisp, legible darker ink shade for any pastel/dopamine color
/// so text inside tinted pills and badges always reads cleanly on light surfaces.
Color legibleInkOf(Color c) {
  final hsl = HSLColor.fromColor(c);
  if (hsl.lightness <= 0.44) return c;
  return hsl
      .withLightness((hsl.lightness * 0.56).clamp(0.28, 0.42))
      .withSaturation((hsl.saturation * 1.18).clamp(0.18, 0.72))
      .toColor();
}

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
