import 'package:flutter/material.dart';

import '../theme/app_motion.dart';

final _scrolls = <String, ScrollController>{};

/// 본체와 커뮤니티의 하단 탭마다 하나씩인 스크롤. 하단 메뉴가 화면 밖에서 맨 위로 올릴 수 있게 주소로 찾는다.
/// 앱이 켜져 있는 동안 남아 버리지 않는다.
ScrollController tabScroll(String path) => _scrolls.putIfAbsent(path, ScrollController.new);

/// 켜진 하단 탭을 다시 눌렀을 때 보던 화면을 맨 위로 올린다.
void scrollToTop(BuildContext context, ScrollController scroll) {
  if (!scroll.hasClients) return;
  final duration = AppMotion.of(context, AppMotion.normal);
  if (duration == Duration.zero) return scroll.jumpTo(0);
  scroll.animateTo(0, duration: duration, curve: AppMotion.enter);
}
