import 'package:flutter/material.dart';

/// 웹(web/app/globals.css)의 SEED 토큰과 세종 크림슨. 이름은 SEED의 역할 이름을 따른다.
class AppColors {
  const AppColors._({
    required this.bgDefault,
    required this.bgBasement,
    required this.bgFloating,
    required this.bgNeutralWeak,
    required this.bgBrandWeak,
    required this.strokeWeak,
    required this.fgNeutral,
    required this.fgMuted,
    required this.fgSubtle,
    required this.fgPlaceholder,
    required this.fgBrand,
    required this.fgCritical,
  });

  final Color bgDefault;
  final Color bgBasement;
  final Color bgFloating;
  final Color bgNeutralWeak;
  final Color bgBrandWeak;
  final Color strokeWeak;
  final Color fgNeutral;
  final Color fgMuted;
  final Color fgSubtle;
  final Color fgPlaceholder;
  final Color fgBrand;
  final Color fgCritical;

  static const light = AppColors._(
    bgDefault: Color(0xFFFFFFFF),
    bgBasement: Color(0xFFF3F4F5),
    bgFloating: Color(0xFFFFFFFF),
    bgNeutralWeak: Color(0xFFF3F4F5),
    bgBrandWeak: Color(0xFFFDF0F2),
    strokeWeak: Color(0x23000F33),
    fgNeutral: Color(0xFF1A1C20),
    fgMuted: Color(0xFF555D6D),
    fgSubtle: Color(0xFF868B94),
    fgPlaceholder: Color(0xFFB0B3BA),
    fgBrand: Color(0xFFC3002F),
    fgCritical: Color(0xFFFA342C),
  );

  static const dark = AppColors._(
    bgDefault: Color(0xFF16171B),
    bgBasement: Color(0xFF000000),
    bgFloating: Color(0xFF1D2025),
    bgNeutralWeak: Color(0xFF2B2E35),
    bgBrandWeak: Color(0xFF2E1F22),
    strokeWeak: Color(0x46D0DEFF),
    fgNeutral: Color(0xFFF3F4F5),
    fgMuted: Color(0xFFDCDEE3),
    fgSubtle: Color(0xFFB0B3BA),
    fgPlaceholder: Color(0xFF868B94),
    fgBrand: Color(0xFFE2405F),
    fgCritical: Color(0xFFFF6E60),
  );

  /// 크림슨이나 지도의 번호처럼 진한 색 위에 얹는 글자와 아이콘.
  static const onSolid = Color(0xFFFFFFFF);

  static AppColors of(Brightness brightness) => brightness == Brightness.dark ? dark : light;
}

extension AppColorsContext on BuildContext {
  AppColors get colors => AppColors.of(Theme.of(this).brightness);
}
