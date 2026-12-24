import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/club/domain/entities/club.dart';
import '../../features/club/presentation/club_service.dart';
import '../../features/club/presentation/pages/club_apply_page.dart';
import '../../features/club/presentation/pages/club_detail_page.dart';
import '../../features/club/presentation/pages/club_introduction_page.dart';
import '../../features/club/presentation/pages/club_manage_page.dart';
import '../../features/club/presentation/pages/club_members_page.dart';
import '../../features/club/presentation/pages/club_post_page.dart';
import '../../features/club/presentation/pages/club_rooms_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../member_page.dart';
import '../service_shell.dart';

/// 동아리 화면의 주소. 로그인해야 보는 화면은 memberPage로 감싼다.
List<RouteBase> clubRoutes(SessionStore session) => [
  // 서비스의 탭과 apply는 :id보다 먼저 둔다
  ...serviceRoutes(session, clubService),
  GoRoute(
    path: '/clubs/apply',
    builder: (_, state) =>
        memberPage(session, GuestTab.clubs, ClubApplyPage(clubId: state.uri.queryParameters['club'])),
  ),
  GoRoute(
    path: '/clubs/:id',
    builder: (_, state) => ClubDetailPage(id: state.pathParameters['id']!),
  ),
  GoRoute(
    path: '/clubs/:id/members',
    builder: (_, state) => memberPage(session, GuestTab.clubs, ClubMembersPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/clubs/:id/rooms',
    builder: (_, state) => memberPage(session, GuestTab.clubs, ClubRoomsPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/clubs/:id/manage',
    builder: (_, state) => memberPage(session, GuestTab.clubs, ClubManagePage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/clubs/:id/manage/introduction',
    builder: (_, state) => memberPage(session, GuestTab.clubs, ClubIntroductionPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/clubs/:id/manage/posts/:postId',
    builder: (_, state) => memberPage(
      session,
      GuestTab.clubs,
      ClubPostPage(
        id: state.pathParameters['id']!,
        postId: state.pathParameters['postId']!,
        type: state.uri.queryParameters['type'] == ClubPostType.news.name ? ClubPostType.news : ClubPostType.recruit,
      ),
    ),
  ),
];
