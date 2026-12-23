import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// 지도에서만 쓰는 색. 웹의 지도가 읽는 SEED 토큰과 같은 값이고, 앱 색에 있는 것은 그대로 가져온다.
class MapColors {
  MapColors._(this.base, {required this.green, required this.field, required this.water, required bool night})
    : road = _lighten(night ? const Color(0xFF393D46) : const Color(0xFFDCDEE3), night ? .1 : 0),
      lane = _lighten(base.fgPlaceholder, night ? -.18 : 0),
      walk = _lighten(night ? const Color(0xFF5B606A) : const Color(0xFFD1D3D8), night ? .12 : 0),
      steps = _lighten(base.fgSubtle, night ? .1 : 0),
      glow = night;

  factory MapColors.of(BuildContext context) => Theme.of(context).brightness == Brightness.dark
      ? MapColors._(
          AppColors.dark,
          green: const Color(0xFF202926),
          field: const Color(0xFF20493B),
          water: const Color(0xFF1E3352),
          night: true,
        )
      : MapColors._(
          AppColors.light,
          green: const Color(0xFFEDFAF6),
          field: const Color(0xFFB9E9D2),
          water: const Color(0xFFE2EDFC),
          night: false,
        );

  final AppColors base;
  final Color green;
  final Color field;
  final Color water;
  final Color road;
  final Color lane;
  final Color walk;
  final Color steps;

  /// 어두운 화면에서는 행사 건물 둘레에 빛이 번진다.
  final bool glow;

  Color get land => base.bgNeutralWeak;
  Color get building => base.bgFloating;
  Color get edge => base.fgNeutral;
  Color get live => base.fgBrand;

  static Color _lighten(Color color, double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl.withLightness((hsl.lightness + amount).clamp(0, 1)).toColor();
  }
}
