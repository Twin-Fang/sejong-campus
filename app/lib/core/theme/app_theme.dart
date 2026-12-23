import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';

ThemeData buildTheme(Brightness brightness) {
  final colors = AppColors.of(brightness);
  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: colors.bgDefault,
    colorScheme: ColorScheme.fromSeed(
      seedColor: colors.fgBrand,
      brightness: brightness,
      primary: colors.fgBrand,
      onPrimary: Colors.white,
      surface: colors.bgDefault,
      onSurface: colors.fgNeutral,
      error: colors.fgCritical,
    ),
    // 크기는 웹의 --font-12 ~ --font-18 단계를 쓴다
    textTheme: TextTheme(
      headlineMedium: TextStyle(fontSize: 26, height: 1.3, fontWeight: FontWeight.w800, color: colors.fgNeutral),
      titleLarge: TextStyle(fontSize: 18, height: 1.4, fontWeight: FontWeight.w700, color: colors.fgNeutral),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w600, color: colors.fgNeutral),
      bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: colors.fgMuted),
      labelLarge: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      labelSmall: const TextStyle(fontSize: 13, letterSpacing: 0),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.bgDefault,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: colors.bgFloating, surfaceTintColor: Colors.transparent),
    dividerTheme: DividerThemeData(color: colors.strokeWeak, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colors.fgNeutral,
      contentTextStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: colors.bgDefault),
      actionTextColor: colors.bgDefault,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
    ),
  );
}
