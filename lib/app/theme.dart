import 'package:material_ui/material_ui.dart';

/// Colour tokens of the approved design (design_system.md), shared with the web.
abstract final class AppColors {
  static const page = Color(0xFFEEEEF0);
  static const ink = Color(0xFF1C1C1E);
  static const muted = Color(0xFF58585E);
  static const control = Color(0xFF2A2A2D);
  static const line = Color(0xFFE2E2E6);
  static const alert = Color(0xFFB42318);
  static const low = Color(0xFFFBEFCF);
  static const lowInk = Color(0xFF754708);
  static const empty = Color(0xFFFBE4E2);
  static const emptyInk = Color(0xFF8F1C13);
  static const white = Color(0xFFFFFFFF);
}

/// Radii shared by cards, rows and tags.
abstract final class AppRadius {
  static const card = 24.0;
  static const pill = 999.0;
}

// Inter is not bundled (no font file available offline), so the platform
// default font is used.
final appTheme = _buildTheme();

ThemeData _buildTheme() {
  const scheme = ColorScheme.light(
    primary: AppColors.control,
    onPrimary: AppColors.white,
    secondary: AppColors.control,
    onSecondary: AppColors.white,
    error: AppColors.alert,
    onError: AppColors.white,
    surface: AppColors.white,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    outline: AppColors.line,
    outlineVariant: AppColors.line,
  );
  const pill = StadiumBorder();
  const buttonSize = Size.fromHeight(56);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.page,
    dividerColor: AppColors.line,
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: 1,
      space: 1,
    ),
    textTheme: Typography.blackMountainView.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    cardTheme: CardThemeData(
      color: AppColors.white.withValues(alpha: 0.82),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.control,
        foregroundColor: AppColors.white,
        minimumSize: buttonSize,
        shape: pill,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.control,
        foregroundColor: AppColors.white,
        minimumSize: buttonSize,
        shape: pill,
        elevation: 0,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: buttonSize,
        shape: pill,
        side: const BorderSide(color: AppColors.line),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.ink,
        minimumSize: const Size(48, 48),
        shape: pill,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: const BorderSide(color: AppColors.control, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        borderSide: const BorderSide(color: AppColors.alert),
      ),
      labelStyle: const TextStyle(color: AppColors.muted),
      hintStyle: const TextStyle(color: AppColors.muted),
      errorStyle: const TextStyle(color: AppColors.alert),
    ),
  );
}
