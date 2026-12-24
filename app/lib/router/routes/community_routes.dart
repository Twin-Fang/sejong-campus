import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/community/presentation/pages/community_page.dart';
import '../../features/community/presentation/pages/notifications_page.dart';
import '../../features/community/presentation/pages/post_form_page.dart';
import '../../features/community/presentation/pages/post_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../member_page.dart';

/// 커뮤니티 화면의 주소. 모두 로그인해야 쓰고, 이용 동의는 화면이 묻는다.
List<RouteBase> communityRoutes(SessionStore session) => [
  GoRoute(path: '/community', builder: (_, _) => memberPage(session, GuestTab.community, const CommunityPage())),
  // 글 id보다 먼저 두어야 알림함과 글쓰기가 글로 읽히지 않는다
  GoRoute(
    path: '/community/notifications',
    builder: (_, _) => memberPage(session, GuestTab.community, const CommunityNotificationsPage()),
  ),
  GoRoute(
    path: '/community/write',
    builder: (_, state) =>
        memberPage(session, GuestTab.community, PostFormPage(boardId: state.uri.queryParameters['board'])),
  ),
  GoRoute(
    path: '/community/:id',
    builder: (_, state) => memberPage(session, GuestTab.community, PostPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/community/:id/edit',
    builder: (_, state) => memberPage(session, GuestTab.community, PostFormPage(postId: state.pathParameters['id'])),
  ),
];
