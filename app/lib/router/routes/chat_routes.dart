import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/chat/presentation/pages/chat_room_page.dart';
import '../../features/club/presentation/club_chat.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/market/presentation/market_chat.dart';
import '../member_page.dart';

/// 채팅방의 주소. 서버가 알림에 넣는 주소와 같다. 목록은 서비스의 탭이다.
List<RouteBase> chatRoutes(SessionStore session) => [
  GoRoute(
    path: '/chat/:id',
    builder: (_, state) => memberPage(
      session,
      GuestTab.chat,
      ChatRoomPage(key: state.pageKey, id: state.pathParameters['id']!, serviceOf: _serviceOf),
    ),
  ),
];

/// 방의 종류(서버의 ChatRoomKind)가 딸린 서비스. 다른 서비스가 채팅을 쓰면 여기에 더한다.
ChatService _serviceOf(String kind) => kind == 'CLUB_GROUP' ? clubChat : marketChat;
