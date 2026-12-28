import 'package:flutter/painting.dart';

/// 연습 화면의 색. 학교 수강신청 화면의 색이라 앱의 테마와 따로 두고, 다크 모드에서도 바꾸지 않는다.
abstract final class SchoolColors {
  static const strip = Color(0xFF23272E);
  static const background = Color(0xFFFFFFFF);

  static const red = Color(0xFFC10D30);
  static const redPressed = Color(0xFFA30B28);
  static const navy = Color(0xFF344B5C);
  static const navyPressed = Color(0xFF263946);
  static const headRed = Color(0xFF982A3F);
  static const headNavy = Color(0xFF2E4355);
  static const headGradient = LinearGradient(colors: [headRed, headNavy]);
  static const searchGradient = LinearGradient(colors: [Color(0xFF962340), Color(0xFF354052)]);
  static const bar = Color(0xFFD2556E);
  static const warning = Color(0xFFB51532);

  static const ink = Color(0xFF222222);
  static const text = Color(0xFF333333);
  static const fieldText = Color(0xFF444444);
  static const subtleText = Color(0xFF555555);
  static const mutedText = Color(0xFF666666);
  static const disabledText = Color(0xFF888888);

  static const frame = Color(0xFF444444);
  static const line = Color(0xFFC5C5C5);
  static const rowLine = Color(0xFFCCCCCC);
  static const emptyLine = Color(0xFFBBBBBB);
  static const fieldLine = Color(0xFFC9C9C9);
  static const lockedLine = Color(0xFFAAAAAA);
  static const field = Color(0xFFEBEBEB);
  static const locked = Color(0xFFF1F1F1);
  static const required = Color(0xFFE03030);
  static const disabled = Color(0xFFF3F3F3);
  static const disabledLine = Color(0xFFA0A0A0);
  static const optionPressed = Color(0xFFF0F0F0);
  static const optionPicked = Color(0xFFA3203C);

  static const rowNumber = Color(0xFFE6F1F8);
  static const rowFocus = Color(0xFFFEF9E3);

  static const dialogMask = Color(0x4DCACACA);
  static const queueMask = Color(0x47000000);
  static const okIcon = Color(0xFF706D9E);
  static const alertIcon = Color(0xFFC2C2C2);
  static const codeGradient = LinearGradient(
    colors: [Color(0xFF5C5C5C), Color(0xFF7D7D7D), Color(0xFFA5A5A5)],
    stops: [0, 0.45, 1],
  );
  static const codeText = Color(0xFF0A0A0A);
  static const focusLine = Color(0xFF111111);
  static const focusField = Color(0xFFEEF2FD);
  static const seatsLeft = Color(0xFF1479A5);

  static const processing = Color(0xFFFAFAFA);
  static const processingLine = Color(0xFFB5B5B5);
  static const stripeLine = Color(0xFF3F5F9C);
  static const stripeLight = Color(0xFF7CA3EE);
  static const stripeDark = Color(0xFF5D86CF);

  static const queueAccent = Color(0xFF567FF7);
  static const queueCount = Color(0xFF12B812);
  static const queueStopLine = Color(0xFFE3E3E3);
  static const toTop = Color(0xFF434446);
}
