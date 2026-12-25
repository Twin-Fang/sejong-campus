import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/meet/presentation/pages/meet_form_page.dart';
import '../../features/meet/presentation/pages/meet_invite_page.dart';
import '../../features/meet/presentation/pages/meet_join_page.dart';
import '../../features/meet/presentation/pages/meet_room_page.dart';
import '../../features/meet/presentation/pages/meets_page.dart';
import '../../features/meet/presentation/widgets/meet_gate.dart';
import '../member_page.dart';

/// 약속의 주소. /meets/:id는 서버(MeetService)가 알림에 넣는 주소이고, /meets/join은 초대 링크와 QR의 주소다.
List<RouteBase> meetRoutes(SessionStore session) => [
  GoRoute(path: '/meets', builder: (_, _) => memberPage(session, GuestTab.meets, const MeetsPage())),
  // 아래의 /meets/:id보다 먼저 있어야 방의 id로 읽히지 않는다
  GoRoute(
    path: '/meets/new',
    builder: (_, state) =>
        memberPage(session, GuestTab.meets, MeetGate(child: MeetCreatePage(roomId: state.uri.queryParameters['room']))),
  ),
  GoRoute(
    path: '/meets/join',
    builder: (_, state) =>
        memberPage(session, GuestTab.meets, MeetJoinPage(code: state.uri.queryParameters['code'] ?? '')),
  ),
  GoRoute(
    path: '/meets/:id',
    builder: (_, state) => memberPage(
      session,
      GuestTab.meets,
      MeetGate(
        key: state.pageKey,
        child: MeetRoomPage(id: state.pathParameters['id']!),
      ),
    ),
  ),
  GoRoute(
    path: '/meets/:id/edit',
    builder: (_, state) =>
        memberPage(session, GuestTab.meets, MeetGate(child: MeetEditPage(id: state.pathParameters['id']!))),
  ),
  GoRoute(
    path: '/meets/:id/invite',
    builder: (_, state) => memberPage(
      session,
      GuestTab.meets,
      MeetInvitePage(id: state.pathParameters['id']!, roomId: state.uri.queryParameters['room']),
    ),
  ),
  GoRoute(
    path: '/meets/:id/invite/people',
    builder: (_, state) => memberPage(session, GuestTab.meets, MeetPeoplePage(id: state.pathParameters['id']!)),
  ),
];
