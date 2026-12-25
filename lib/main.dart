import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'glass.dart';
import 'home/home_page.dart';
import 'model.dart';

export 'home/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [storage.overrideWithValue(prefs)],
      child: const MyApp(),
    ),
  );
}

final router = GoRouter(
  routes: [GoRoute(path: '/', builder: (c, s) => const Home())],
);

class MyApp extends ConsumerWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = AppThemeMode.fromKey(
      ref.watch(settings.select((s) => s['theme'] as String?)),
    );
    final p = AppPalette.resolve(mode);
    const brightness = Brightness.light;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: p.accent,
          brightness: brightness,
          surface: p.elevated,
        ).copyWith(
          primary: p.accent,
          onPrimary: p.primaryFg,
          secondary: p.accentInk,
          surface: p.elevated,
          onSurface: p.textPrimary,
          onSurfaceVariant: p.textSecondary,
          outline: p.border,
          outlineVariant: p.divider,
          error: p.danger,
        );
    final themeData = ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      fontFamilyFallback: const ['PingFang SC', 'Noto Sans CJK SC'],
      extensions: [p],
      dividerColor: p.divider,
      dialogTheme: DialogThemeData(
        backgroundColor: p.elevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: p.textPrimary,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.elevated,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.textTertiary.withValues(alpha: 0.45),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        textColor: p.textPrimary,
        iconColor: p.textSecondary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: TextStyle(color: p.textTertiary),
        labelStyle: TextStyle(color: p.textSecondary),
        prefixIconColor: p.textSecondary,
        suffixIconColor: p.textSecondary,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.pillBg,
        selectedColor: p.pillSelectedBg,
        labelStyle: TextStyle(color: p.pillFg),
        secondaryLabelStyle: TextStyle(color: p.pillSelectedFg),
        side: BorderSide(color: p.pillBorder, width: 0.8),
        shape: const StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.primaryBg,
        contentTextStyle: TextStyle(color: p.primaryFg),
        actionTextColor: p.accentSoft,
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 84),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: p.accent),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          side: BorderSide(color: p.border, width: 1),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primaryBg,
          foregroundColor: p.primaryFg,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.primaryFg : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.primaryBg : p.track,
        ),
      ),
    );
    return MaterialApp.router(
      routerConfig: router,
      title: 'Offer',
      debugShowCheckedModeBanner: false,
      theme: themeData,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('zh', 'CN')],
    );
  }
}
