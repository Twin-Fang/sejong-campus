import 'package:flutter/services.dart';

/// 진동. 세기가 아니라 쓰임으로 고르고, 한 동작에 한 번만 낸다. 화면만 옮기는 누름에는 넣지 않는다.
abstract final class AppHaptics {
  /// 설정에서 끄면 모든 진동이 멈춘다.
  static bool enabled = true;

  /// 칩, 스위치, 탭처럼 여럿 가운데 하나를 고를 때.
  static void select() => _play(HapticFeedback.selectionClick);

  /// 저장, 질문 보내기, 지도에서 건물 고르기처럼 손끝에 닿은 느낌이 필요할 때.
  static void light() => _play(HapticFeedback.lightImpact);

  /// 로그인, 첫 설정처럼 한 가지 일을 마쳤을 때.
  static void success() => _play(HapticFeedback.successNotification);

  /// 하려던 일이 되지 않았을 때.
  static void error() => _play(HapticFeedback.errorNotification);

  static void _play(Future<void> Function() haptic) {
    if (enabled) haptic();
  }
}
