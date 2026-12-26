import 'package:flutter/widgets.dart';

/// 움직임의 시간과 곡선. 화면에서는 숫자를 적지 않고 여기 있는 것만 쓴다.
abstract final class AppMotion {
  /// 누르는 순간의 반응.
  static const press = Duration(milliseconds: 100);

  /// 색이나 아이콘이 바뀔 때.
  static const fast = Duration(milliseconds: 180);

  /// 자리나 크기가 바뀔 때.
  static const normal = Duration(milliseconds: 300);

  /// 그래프의 점이 새 자리로 갈 때.
  static const move = Duration(milliseconds: 700);

  /// 지도처럼 화면 전체가 움직일 때.
  static const slow = Duration(milliseconds: 500);

  /// 기다리는 동안 되풀이하는 움직임의 한 바퀴.
  static const loop = Duration(milliseconds: 1000);

  /// 스켈레톤에 빛이 한 번 지나가는 시간(SEED와 같다).
  static const shimmer = Duration(milliseconds: 1500);

  /// 새로 고칠 때 빛이 화면 끝까지 번지는 시간.
  static const glow = Duration(milliseconds: 800);

  /// 옮겨 간 자리를 잠깐 짚어 줄 때.
  static const highlight = Duration(milliseconds: 1400);

  /// 화면 위 알림이 머무는 시간. 버튼이 있으면 누를 틈을 더 준다.
  static const notice = Duration(milliseconds: 2500);
  static const longNotice = Duration(milliseconds: 4000);
  static const noticeWithAction = Duration(milliseconds: 5000);

  /// 앱을 켤 때 시작 화면이 떠 있는 시간. 첫 화면이 자료를 받는 시간과 겹친다.
  static const splash = Duration(milliseconds: 2500);

  /// 그중 캐릭터가 튀어 와 모이는 시간. 남는 시간은 모인 모습을 보여 준다.
  static const splashMotion = Duration(milliseconds: 1500);

  /// 나에게서 관심 분야가 하나씩 이어지는 시간.
  static const connect = Duration(milliseconds: 1200);

  /// 하단 메뉴에서 새로 고르거나 질문 단추를 누를 때 톡 커지는 시간과 처음 크기, 곡선.
  static const select = Duration(milliseconds: 450);
  static const selectFrom = .88;
  static const askFrom = .78;
  static const spring = Cubic(.34, 1.56, .64, 1);

  /// 차례로 나타날 때 하나씩 늦어지는 사이와, 올라오는 거리.
  static const stagger = Duration(milliseconds: 60);
  static const rise = 12.0;

  /// 다른 서비스에 들어갈 때 뒤에 남는 화면이 물러나는 크기.
  static const recede = .96;

  /// 되풀이하는 그림이 한 장면에 나아가는 가장 긴 시간.
  static const frameMost = Duration(milliseconds: 50);

  /// 두 번 누른 것으로 보는 사이.
  static const doubleTap = Duration(milliseconds: 300);

  /// 첫 소개의 장면이 한 바퀴 도는 시간. 질문, 시간표, 카드 두 장, 알림의 차례다.
  static const introAsk = Duration(milliseconds: 5600);
  static const introTimetable = Duration(milliseconds: 4600);
  static const introCards = Duration(milliseconds: 4000);
  static const introAlarm = Duration(milliseconds: 4000);

  /// 첫 소개에서 내 브레인이 다음 보기로 넘어가는 사이.
  static const introBrain = Duration(milliseconds: 1800);

  /// 첫 소개의 마지막 장에서 글자가 모이는 시간과 공이 문 앞으로 구르는 시간.
  static const gather = Duration(milliseconds: 1300);
  static const roll = Duration(milliseconds: 700);

  /// 첫 소개의 정문에서 멀어지며 홈이 나타나는 시간.
  static const gateZoom = Duration(milliseconds: 1500);

  // 웹(web/app/globals.css)과 같은 곡선
  static const standard = Cubic(.4, 0, .2, 1);
  static const easing = Cubic(.35, 0, .35, 1);
  static const enter = Cubic(.2, .7, .2, 1);
  static const bounce = Cubic(.3, 1.4, .5, 1);

  /// 기기에서 "동작 줄이기"를 켰으면 움직이지 않고 바로 바뀐다.
  /// iOS의 설정은 disableAnimations가 아니라 reduceMotion으로 온다.
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) || View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion
      ? Duration.zero
      : duration;
}
