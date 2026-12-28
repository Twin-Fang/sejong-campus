import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_font.dart';

/// 글 목록, 글과 댓글, 글쓰기의 글자. 크기를 바꿀 때 여기만 고친다.
abstract final class CommunityText {
  static final postTitle = _style(20, 28, AppFont.bold, AppColors.light.fgNeutral);
  static final heading = _style(20, 26, AppFont.bold, AppColors.light.fgNeutral);
  static final rowTitle = _style(AppFont.s15, 20, AppFont.bold, AppColors.light.fgNeutral);
  static final preview = _style(AppFont.s15, 20, AppFont.regular, AppColors.light.fgMuted);
  static final body = _style(AppFont.s15, 20, AppFont.regular, AppColors.light.fgNeutral);
  static final name = _style(AppFont.s15, 20, AppFont.bold, AppColors.light.fgNeutral);
  static final meta = _style(AppFont.s13, 18, AppFont.regular, AppColors.light.fgSubtle);
  static final cardName = _style(AppFont.s13, 20, AppFont.semibold, AppColors.light.fgNeutral);
  static final cardTitle = _style(AppFont.s15, 18, AppFont.bold, AppColors.light.fgNeutral);
  static final cardPreview = _style(AppFont.s15, 18, AppFont.regular, AppColors.light.fgMuted);
  static final cardBoard = _style(AppFont.s12, 16, AppFont.regular, AppColors.light.fgSubtle);
  static final boardNews = _style(AppFont.s14, 20, AppFont.regular, AppColors.light.fgMuted);
  static final action = _style(AppFont.s14, 20, AppFont.bold, AppColors.light.fgSubtle);
  static final pick = _style(AppFont.s12, 16, AppFont.bold, AppColors.light.fgBrand);

  // Flutter가 줄의 위아래를 저마다 올림해서 한 줄이 1 커진다. 재 둔 줄 간격이 나오게 1을 뺀다
  static TextStyle _style(double size, double line, FontWeight weight, Color color) => TextStyle(
    fontSize: size,
    height: (line - 1) / size,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    fontWeight: weight,
    color: color,
  );
}
