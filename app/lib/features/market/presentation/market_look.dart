import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_font.dart';

/// 장터 화면의 치수. 값의 근거는 이슈 #1146이다.
abstract final class MarketSize {
  /// 화면의 좌우 여백.
  static const side = 16.0;

  /// 누르는 칸의 가장 작은 크기.
  static const touch = 44.0;

  // 머리줄
  static const bar = 56.0;
  static const barIcon = 26.0;
  static const searchCircle = 46.0;
  static const categories = 45.0;

  // 칩의 보이는 높이
  static const chip = 36.0;
  static const formChip = 38.0;
  static const mineChip = 40.0;
  static const chipGap = 8.0;

  // 목록의 줄
  static const photo = 128.0;
  static const cardPhoto = 72.0;
  static const photoRadius = 8.0;
  static const photoGap = 14.0;
  static const cardGap = 11.0;
  static const badgeRadius = 4.0;

  // 글쓰기 단추와 메뉴
  static const write = Size(98, 48);
  static const writeSmall = 56.0;
  static const writeSide = 20.0;
  static const menuWidth = 180.0;
  static const menuGap = 12.0;
  static const menuRise = 12.0;

  /// 글쓰기 단추가 마지막 글을 가리지 않게 비우는 높이.
  static const writeSpace = 72.0;

  // 글 보기
  static const shade = 130.0;
  static const avatar = 43.0;
  static const heart = 30.0;
  static const status = 40.0;

  // 아래 단추
  static const button = 52.0;
  static const dockRadius = 10.0;

  // 글 쓰기
  static const fieldRadius = 6.0;
  static const fieldPad = 14.0;
  static const fieldGap = 32.0;
  static const labelGap = 12.0;
  static const upload = 64.0;
  static const uploadRadius = 4.0;

  // 내 거래
  static const cardHeart = 26.0;
  static const cardRadius = 16.0;
  static const cardPad = 16.0;
  static const cardButton = 36.0;
}

/// 장터의 글자. 이름 옆의 수는 크기와 줄 높이다.
abstract final class MarketText {
  static TextStyle _of(double size, double line, FontWeight weight, Color color) => TextStyle(
    fontSize: size,
    height: line / size,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: 0,
    fontWeight: weight,
    color: color,
  );

  static AppColors get _colors => AppColors.light;

  static final pageTitle = _of(20, 28, AppFont.bold, _colors.fgNeutral);
  static final barTitle = _of(17, 24, AppFont.bold, _colors.fgNeutral);
  static final barAction = _of(15, 22, AppFont.regular, _colors.fgSubtle);
  static final chip = _of(14, 20, FontWeight.w500, _colors.fgNeutral);

  static final name = _of(16, 22, AppFont.regular, _colors.fgNeutral);
  static final sub = _of(13, 18, AppFont.regular, _colors.fgSubtle);
  static final count = _of(14, 18, AppFont.regular, _colors.fgSubtle);
  static final cellName = _of(14, 20, AppFont.regular, _colors.fgNeutral);
  static final cellPrice = _of(15, 22, AppFont.bold, _colors.fgNeutral);
  static final price = _of(16, 22, AppFont.bold, _colors.fgNeutral);
  static final priceNote = _of(13, 22, AppFont.regular, _colors.fgMuted);
  static final badge = _of(11, 19, AppFont.bold, AppColors.onSolid);
  static final menu = _of(16, 22, AppFont.regular, _colors.fgNeutral);
  static final write = _of(16, 22, AppFont.bold, AppColors.onSolid);

  static final author = _of(15, 22, AppFont.bold, _colors.fgNeutral);
  static final status = _of(14, 20, AppFont.bold, _colors.fgNeutral);
  static final title = _of(22, 30, AppFont.bold, _colors.fgNeutral);
  static final cost = _of(20, 26, AppFont.bold, _colors.fgNeutral);
  static final costNote = _of(14, 26, AppFont.regular, _colors.fgMuted);
  static final meta = _of(14, 20, AppFont.regular, _colors.fgSubtle);
  static final content = _of(16, 24, AppFont.regular, _colors.fgNeutral);
  static final section = _of(18, 26, AppFont.bold, _colors.fgNeutral);
  static final note = _of(14, 21, AppFont.regular, _colors.fgSubtle);
  static final number = _of(12, 24, AppFont.bold, AppColors.onSolid);
  static final dock = _of(18, 26, AppFont.bold, AppColors.onSolid);
  static final dockSide = _of(16, 24, AppFont.bold, _colors.fgNeutral);

  static final label = _of(13, 18, AppFont.bold, _colors.fgNeutral);
  static final field = _of(16, 24, AppFont.regular, _colors.fgNeutral);
  static final hint = _of(16, 24, AppFont.regular, _colors.fgSubtle);
  static final help = _of(13, 19, AppFont.regular, _colors.fgSubtle);
  static final send = _of(17, 24, AppFont.bold, AppColors.onSolid);

  static final cardState = _of(14, 20, AppFont.bold, _colors.fgNeutral);
}
