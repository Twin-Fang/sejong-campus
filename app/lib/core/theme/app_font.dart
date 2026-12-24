import 'package:flutter/widgets.dart';

/// 글자 크기와 굵기. 이름의 숫자가 곧 값이다. 화면에서는 되도록 테마의 글자 모양(textTheme)을 쓴다.
abstract final class AppFont {
  static const s11 = 11.0;
  static const s12 = 12.0;
  static const s13 = 13.0;
  static const s14 = 14.0;
  static const s15 = 15.0;
  static const s16 = 16.0;
  static const s18 = 18.0;
  static const s21 = 21.0;
  static const s22 = 22.0;
  static const s26 = 26.0;

  /// 첫 소개의 큰 영어 낱말.
  static const s68 = 68.0;

  static const regular = FontWeight.w400;
  static const semibold = FontWeight.w600;
  static const bold = FontWeight.w700;
  static const extraBold = FontWeight.w800;
  static const black = FontWeight.w900;
}
