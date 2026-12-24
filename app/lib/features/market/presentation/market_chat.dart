import 'package:flutter/widgets.dart';

import '../../../router/service_shell.dart';
import '../domain/entities/market_item.dart';

// 장터에서 채팅으로 이어지는 곳은 모두 여기에 있다. 채팅 화면(#734의 2단계)이 생기면 이 파일을 채운다

/// 하단 메뉴에서 내 거래 다음에 놓는 탭.
const marketChatTabs = <ServiceTab>[];

/// 글에서 채팅방을 여는 일. 열 수 없으면 null이고 "채팅하기"가 눌리지 않는다.
VoidCallback? marketChatAction(BuildContext context, MarketItem item) => null;
