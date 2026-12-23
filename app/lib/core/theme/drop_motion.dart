import 'package:flutter/animation.dart';

/// 하단 탭의 돋보기가 물방울처럼 늘어나 질문 칸이 되고 물결이 퍼지는 움직임의 때.
/// [open]과 [close] 말고는 열기 시작한 때부터 잰 초다.
abstract final class DropMotion {
  static const open = Duration(milliseconds: 1500);

  /// 닫을 때는 연 움직임을 거꾸로, 더 빠르게 훑는다.
  static const close = Duration(milliseconds: 940);

  /// 손을 뗀 방울이 출렁이다 멎는 시간.
  static const settle = Duration(milliseconds: 900);

  /// 손끝에서 번지는 동그란 물결과, 두 번째 물결이 늦어지는 사이.
  static const ripple = Duration(milliseconds: 800);
  static const rippleGap = .18;

  /// 하단 탭의 단추가 검색 화면의 물방울과 자리를 바꾸는 때. 전체를 1로 본 값이다.
  static const handOver = .03;

  /// 눌려서 납작해지는 시간.
  static const press = .15;

  /// 양 끝이 먼저 흘러가고, 가운데가 뒤따라 차오르고, 색이 바뀐다.
  static const spread = .1;
  static const fill = .2;
  static const tone = .24;
  static const toneLength = .28;

  /// 물결 세 겹이 퍼지기 시작하는 때. 마지막 물결 안쪽이 검색 화면이다.
  static const waveStart = .06;
  static const waves = [.12, .21, .3];

  /// 한 겹이 다 퍼지는 시간. 웹의 화면 밝기 전환(web/lib/reveal.ts)과 같다.
  static const waveLength = .7;

  /// 질문 칸의 글이 나타나는 때.
  static const hint = .5;
  static const hintLength = .2;

  /// 질문 칸이 다 펴진 때. 이때 키보드를 올린다.
  static const settled = .9;

  /// 화면의 글이 하나씩 올라오는 때.
  static const content = .54;
  static const contentStep = .045;
  static const contentLength = .3;

  static double seconds(double progress) => progress * open.inMilliseconds / 1000;

  /// 여는 움직임([route]) 가운데 [start]초부터 [length]초 동안 0에서 1로 간다.
  static Animation<double> part(Animation<double> route, double start, double length, [Curve curve = Curves.linear]) {
    final total = seconds(1);
    return CurveTween(
      curve: Interval((start / total).clamp(0, 1), ((start + length) / total).clamp(0, 1), curve: curve),
    ).animate(route);
  }
}
