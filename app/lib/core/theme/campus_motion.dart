import 'package:flutter/animation.dart';

/// 로그인 화면의 밤 캠퍼스가 움직이는 때. 모두 화면이 열린 때부터 잰 초다.
abstract final class CampusMotion {
  /// 캠퍼스가 좌우로 천천히 도는 빠르기와 폭(라디안).
  static const swaySpeed = .25;
  static const sway = .16;

  /// '나'가 떠오르고, 건물에서 선이 하나씩 올라와 이어진다.
  static const start = .2;
  static const me = 1.4;
  static const gap = .14;
  static const lift = .9;
  static const joinAfter = .7;
  static const join = .7;

  /// 다 이어진 뒤 선을 타고 점이 흐르는 빠르기.
  static const flowAfter = 2.4;
  static const flowSpeed = .35;

  /// 아이콘이 떠 있는 동안 오르내리는 빠르기와 폭.
  static const bobSpeed = 1.3;
  static const bob = 2.5;

  /// 동작 줄이기를 켜면 이때의 모습으로 멈춘다.
  static const still = 9.0;

  /// [seconds]에 [begin]부터 [length]초 동안 0에서 1로 간다.
  static double part(double seconds, double begin, double length) =>
      Curves.easeOutCubic.transform(((seconds - begin) / length).clamp(0, 1));
}
