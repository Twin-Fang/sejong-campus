import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/chat/presentation/pages/chat_room_page.dart';
import '../../features/chat/presentation/pages/chats_page.dart';
import '../../features/club/presentation/club_chat.dart';
import '../../features/gather/presentation/gather_chat.dart';
import '../../features/group_chat/presentation/pages/team_create_page.dart';
import '../../features/group_chat/presentation/pages/team_invite_page.dart';
import '../../features/group_chat/presentation/pages/team_join_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/market/presentation/market_chat.dart';
import '../member_page.dart';

/// 모든 채팅과 팀 채팅방 만들기, 채팅방의 주소. 채팅방의 주소는 서버가 알림에 넣는 것과 같다.
/// 장터와 동아리의 채팅 목록은 그 서비스의 탭에도 있다.
List<RouteBase> chatRoutes(SessionStore session) => [
  GoRoute(
    path: '/chat',
    builder: (_, _) => memberPage(session, GuestTab.chat, const ChatsPage(serviceOf: chatServiceOf)),
  ),
  // 아래의 /chat/:id보다 먼저 있어야 방의 id로 읽히지 않는다
  GoRoute(path: '/chat/new', builder: (_, _) => memberPage(session, GuestTab.chat, const TeamCreatePage())),
  GoRoute(
    path: '/chat/join',
    builder: (_, state) =>
        memberPage(session, GuestTab.chat, TeamJoinPage(code: state.uri.queryParameters['code'] ?? '')),
  ),
  GoRoute(
    path: '/chat/:id/invite',
    builder: (_, state) => memberPage(session, GuestTab.chat, TeamInvitePage(roomId: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/chat/:id/invite/people',
    builder: (_, state) => memberPage(session, GuestTab.chat, TeamPeoplePage(roomId: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/chat/:id',
    builder: (_, state) => memberPage(
      session,
      GuestTab.chat,
      ChatRoomPage(key: state.pageKey, id: state.pathParameters['id']!, serviceOf: chatServiceOf),
    ),
  ),
];

/// 친구, 과목, 팀 채팅은 본체의 것이라 채팅 목록으로 돌아간다.
final ChatService _campusChat = (
  home: '/chat',
  top: null,
  invitePath: (room) => room.kind == 'TEAM_GROUP' ? '/chat/${room.id}/invite' : null,
  meetPath: (room) => room.kind == 'TEAM_GROUP' ? '/meets/new?room=${room.id}' : null,
  leaveMessage: (_, room) => leaveMessageOf(room),
  onLeft: null,
);

/// 방의 종류(서버의 ChatRoomKind)가 딸린 서비스. 다른 서비스가 채팅을 쓰면 여기에 더한다.
ChatService chatServiceOf(String kind) => switch (kind) {
  'CLUB_GROUP' || 'CLUB_LEADER_GROUP' => clubChat,
  'MARKET_DIRECT' || 'MARKET_GROUP' => marketChat,
  'GATHER_GROUP' => gatherChat,
  _ => _campusChat,
};
