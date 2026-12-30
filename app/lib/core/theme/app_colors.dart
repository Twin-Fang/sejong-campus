import 'package:flutter/material.dart';

/// 웹(web/app/globals.css)의 SEED 토큰과 세종 크림슨. 이름은 SEED의 역할 이름을 따른다.
class AppColors {
  const AppColors._({
    required this.bgDefault,
    required this.bgBasement,
    required this.bgFloating,
    required this.bgNeutralWeak,
    required this.bgBrandWeak,
    required this.bgPositiveWeak,
    required this.bgCriticalWeak,
    required this.skeletonLight,
    required this.strokeWeak,
    required this.fgNeutral,
    required this.fgMuted,
    required this.fgSubtle,
    required this.fgPlaceholder,
    required this.fgBrand,
    required this.fgCritical,
    required this.fgPositive,
    required this.shadow,
    required this.lessonTones,
    required this.lessonInks,
    required this.todoTones,
  });

  final Color bgDefault;
  final Color bgBasement;
  final Color bgFloating;
  final Color bgNeutralWeak;
  final Color bgBrandWeak;
  final Color bgPositiveWeak;
  final Color bgCriticalWeak;

  /// 스켈레톤 위를 지나가는 빛(--seed-gradient-shimmer-neutral).
  final Color skeletonLight;
  final Color strokeWeak;
  final Color fgNeutral;
  final Color fgMuted;
  final Color fgSubtle;
  final Color fgPlaceholder;
  final Color fgBrand;
  final Color fgCritical;
  final Color fgPositive;
  final Color shadow;

  /// 시간표에서 과목을 구분하는 바탕(팔레트의 200단계). 웹의 TimetableGrid와 차례가 같다.
  final List<Color> lessonTones;

  /// [lessonTones] 위에 쓰는 과목명(팔레트의 800단계). 차례가 같다.
  final List<Color> lessonInks;

  /// 할 일 분류의 색(팔레트의 700단계, 첫째는 크림슨). 번호가 서버에 저장되고 웹의 todo.module.css와 같다.
  final List<Color> todoTones;

  static const light = AppColors._(
    bgDefault: Color(0xFFFFFFFF),
    bgBasement: Color(0xFFF3F4F5),
    bgFloating: Color(0xFFFFFFFF),
    bgNeutralWeak: Color(0xFFF3F4F5),
    bgBrandWeak: Color(0xFFFDF0F2),
    bgPositiveWeak: Color(0xFFDFF6EA),
    bgCriticalWeak: Color(0xFFFFE6E4),
    skeletonLight: Color(0xABFFFFFF),
    strokeWeak: Color(0x23000F33),
    fgNeutral: Color(0xFF1A1C20),
    fgMuted: Color(0xFF555D6D),
    fgSubtle: Color(0xFF868B94),
    fgPlaceholder: Color(0xFFB0B3BA),
    fgBrand: Color(0xFFC3002F),
    fgCritical: Color(0xFFFA342C),
    fgPositive: Color(0xFF12B76A),
    shadow: Color(0x29000F33),
    lessonTones: [
      Color(0xFFFDF0F2),
      Color(0xFFE2EDFC),
      Color(0xFFD9F6E9),
      Color(0xFFFDEFB9),
      Color(0xFFEFEAFE),
      Color(0xFFEEEFF1),
    ],
    lessonInks: [
      Color(0xFFA60028),
      Color(0xFF135FCD),
      Color(0xFF00745F),
      Color(0xFF755B22),
      Color(0xFF6D50CB),
      Color(0xFF555D6D),
    ],
    todoTones: [Color(0xFFC3002F), Color(0xFF217CF9), Color(0xFF079171), Color(0xFF9B7821), Color(0xFF8969EA)],
  );

  /// 이벤트와 배너에서 캐릭터 뒤에 까는 옅은 바탕. 웹의 promotion.module.css, banner.module.css와 같다.
  static const artPink = Color(0xFFFBE1E6);
  static const artYellow = Color(0xFFFDEFB9);
  static const artBlue = Color(0xFFE2EDFC);
  static const artPurple = Color(0xFFEFEAFE);
  static const artGreen = Color(0xFFD9F6E9);

  /// 공부 기록과 순위의 막대. 고른 날과 내 것은 크림슨이다.
  static const bar = Color(0xFFDCDEE3);

  /// 크림슨이나 지도의 번호처럼 진한 색 위에 얹는 글자와 아이콘.
  static const onSolid = Color(0xFFFFFFFF);
}

extension AppColorsContext on BuildContext {
  AppColors get colors => AppColors.light;
}
