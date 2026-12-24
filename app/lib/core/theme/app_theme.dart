import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_font.dart';
import 'app_colors.dart';
import 'app_radius.dart';
import 'app_space.dart';

final appTheme = _buildTheme();

ThemeData _buildTheme() {
  const colors = AppColors.light;
  return ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: colors.bgDefault,
    colorScheme: ColorScheme.fromSeed(
      seedColor: colors.fgBrand,
      primary: colors.fgBrand,
      onPrimary: AppColors.onSolid,
      surface: colors.bgDefault,
      onSurface: colors.fgNeutral,
      error: colors.fgCritical,
    ),
    datePickerTheme: DatePickerThemeData(backgroundColor: colors.bgFloating),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: colors.bgFloating,
      dialBackgroundColor: colors.bgNeutralWeak,
      hourMinuteColor: colors.bgNeutralWeak,
      hourMinuteTextColor: colors.fgNeutral,
      dayPeriodColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? colors.fgNeutral : colors.bgFloating,
      ),
      dayPeriodTextColor: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected) ? colors.bgDefault : colors.fgNeutral,
      ),
    ),
    // 크기는 웹의 --font-12 ~ --font-18 단계를 쓴다
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        fontSize: AppFont.s26,
        height: 1.3,
        fontWeight: AppFont.extraBold,
        color: colors.fgNeutral,
      ),
      // 머리줄의 화면 이름
      headlineSmall: TextStyle(
        fontSize: AppFont.s21,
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
    // 정하지 않으면 버튼과 누른 자국이 알약 모양이 된다
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: _buttonShape)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: _buttonShape)),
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

final _buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r3));

/// 휴대폰의 위아래 시스템 막대를 화면 바탕색에 맞춘다. 없으면 Android의 아래 막대가 밝은 화면에서도 까맣다.
final systemBarStyle = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarBrightness: Brightness.light,
  statusBarIconBrightness: Brightness.dark,
  systemNavigationBarColor: AppColors.light.bgDefault,
  systemNavigationBarIconBrightness: Brightness.dark,
);
