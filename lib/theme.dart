import 'package:material_ui/material_ui.dart';

class WatchColors {
  static const background = Color(0xFF12100C);
  static const surface = Color(0xFF211A11);
  static const surfaceBright = Color(0xFF2D2315);
  static const border = Color(0xFF574326);
  static const primary = Color(0xFFFFA000);
  static const primaryDark = Color(0xFFFF6D00);
  static const yellow = Color(0xFFFFD54F);
  static const text = Color(0xFFFFF8E7);
  static const muted = Color(0xFFCDBB98);
  static const danger = Color(0xFFFF6B6B);
  static const success = Color(0xFF7BD88F);
}

ThemeData buildWatchTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: WatchColors.primary,
        brightness: Brightness.dark,
      ).copyWith(
        primary: WatchColors.primary,
        secondary: WatchColors.yellow,
        surface: WatchColors.surface,
        error: WatchColors.danger,
        onPrimary: const Color(0xFF1A1000),
        onSecondary: const Color(0xFF1A1000),
        onSurface: WatchColors.text,
        onError: const Color(0xFF210000),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: WatchColors.background,
    splashFactory: InkSplash.splashFactory,
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        color: WatchColors.text,
        fontSize: 27,
        height: 1.1,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.5,
      ),
      titleLarge: TextStyle(
        color: WatchColors.text,
        fontSize: 22,
        height: 1.16,
        fontWeight: FontWeight.w800,
      ),
      titleMedium: TextStyle(
        color: WatchColors.text,
        fontSize: 19,
        height: 1.18,
        fontWeight: FontWeight.w800,
      ),
      bodyLarge: TextStyle(
        color: WatchColors.text,
        fontSize: 18,
        height: 1.28,
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: TextStyle(
        color: WatchColors.muted,
        fontSize: 15.5,
        height: 1.25,
        fontWeight: FontWeight.w500,
      ),
      labelLarge: TextStyle(
        fontSize: 18,
        height: 1,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.1,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: WatchColors.surfaceBright,
      hintStyle: const TextStyle(color: Color(0xFF92836A), fontSize: 17),
      labelStyle: const TextStyle(
        color: WatchColors.yellow,
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
      helperStyle: const TextStyle(color: WatchColors.muted, fontSize: 13.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: WatchColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: WatchColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: WatchColors.yellow, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: WatchColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: WatchColors.danger, width: 2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: WatchColors.surfaceBright,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      contentTextStyle: const TextStyle(
        color: WatchColors.text,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: WatchColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: const TextStyle(
        color: WatchColors.text,
        fontSize: 22,
        fontWeight: FontWeight.w900,
      ),
      contentTextStyle: const TextStyle(
        color: WatchColors.muted,
        fontSize: 17,
        height: 1.25,
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: WatchColors.yellow,
    ),
    dividerTheme: const DividerThemeData(
      color: WatchColors.border,
      thickness: 1,
    ),
  );
}
