import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// 지도에서만 쓰는 색. 웹의 지도가 읽는 SEED 토큰과 같은 값이고, 앱 색에 있는 것은 그대로 가져온다.
abstract final class MapColors {
  static const _base = AppColors.light;

  static const green = Color(0xFFEDFAF6);
  static const field = Color(0xFFB9E9D2);
  static const water = Color(0xFFE2EDFC);
  static const road = Color(0xFFDCDEE3);
  static const walk = Color(0xFFD1D3D8);
  static final lane = _base.fgPlaceholder;
  static final steps = _base.fgSubtle;
  static final land = _base.bgNeutralWeak;
  static final building = _base.bgFloating;
  static final edge = _base.fgNeutral;
  static final live = _base.fgBrand;
}
