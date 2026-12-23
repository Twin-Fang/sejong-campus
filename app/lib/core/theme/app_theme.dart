import 'package:flutter/material.dart';

import 'app_font.dart';
import 'app_colors.dart';
import 'app_radius.dart';
import 'app_space.dart';

ThemeData buildTheme(Brightness brightness) {
  final colors = AppColors.of(brightness);
  return ThemeData(
    brightness: brightness,
    scaffoldBackgroundColor: colors.bgDefault,
    colorScheme: ColorScheme.fromSeed(
      seedColor: colors.fgBrand,
      brightness: brightness,
      primary: colors.fgBrand,
      onPrimary: AppColors.onSolid,
      surface: colors.bgDefault,
      onSurface: colors.fgNeutral,
      error: colors.fgCritical,
    ),
    // 크기는 웹의 --font-12 ~ --font-18 단계를 쓴다
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        fontSize: AppFont.s26,
        height: 1.3,
        fontWeight: AppFont.extraBold,
        color: colors.fgNeutral,
      ),
      titleLarge: TextStyle(fontSize: AppFont.s18, height: 1.4, fontWeight: AppFont.bold, color: colors.fgNeutral),
      bodyLarge: TextStyle(fontSize: AppFont.s16, height: 1.5, fontWeight: AppFont.semibold, color: colors.fgNeutral),
      bodyMedium: TextStyle(fontSize: AppFont.s14, height: 1.5, color: colors.fgMuted),
      labelLarge: const TextStyle(fontSize: AppFont.s16, fontWeight: AppFont.bold),
      labelSmall: const TextStyle(fontSize: AppFont.s13, letterSpacing: 0),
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
      // 화면 아래의 주 버튼(높이 56)을 가리지 않게 그 위에 띄운다
      insetPadding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s4, AppSpace.s16, 56 + AppSpace.s28),
      backgroundColor: colors.fgNeutral,
      contentTextStyle: TextStyle(fontSize: AppFont.s16, fontWeight: AppFont.semibold, color: colors.bgDefault),
      actionTextColor: colors.bgDefault,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
    ),
  );
}
