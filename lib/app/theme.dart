import 'package:flutter/material.dart';

/// Colours of the design in design/mmmart-app.figcraft.
abstract final class AppColors {
  static const ink = Color(0xFF17132B);
  static const accent = Color(0xFFFF4D6D);
  static const lime = Color(0xFFC6F432);
  static const paper = Color(0xFFFFF9F0);
}

final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    primary: AppColors.accent,
    surface: AppColors.paper,
    onSurface: AppColors.ink,
  ),
  scaffoldBackgroundColor: AppColors.paper,
);
