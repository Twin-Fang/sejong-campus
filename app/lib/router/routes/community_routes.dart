import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../core/theme/app_motion.dart';
import '../../features/community/presentation/pages/community_activity_page.dart';
import '../../features/community/presentation/pages/post_form_page.dart';
import '../../features/community/presentation/pages/post_page.dart';
import '../../features/feed/presentation/pages/feed_form_page.dart';
import '../../features/feed/presentation/pages/feed_post_page.dart';
import '../../features/feed/presentation/pages/story_form_page.dart';
import '../../features/feed/presentation/pages/story_page.dart';
import '../../features/feed/presentation/start_upload.dart';
import '../../features/gather/domain/entities/gathering.dart';
import '../../features/gather/presentation/pages/apply_page.dart';
import '../../features/gather/presentation/pages/gather_form_page.dart';
import '../../features/gather/presentation/pages/gather_page.dart';
import '../../features/gather/presentation/pages/gathering_page.dart';
import '../../features/gather/presentation/pages/pick_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../../features/official/presentation/pages/my_officials_page.dart';
import '../../features/official/presentation/pages/official_edit_page.dart';
import '../../features/official/presentation/pages/official_operators_page.dart';
import '../../features/official/presentation/pages/official_profile_page.dart';
import '../member_page.dart';

/// 커뮤니티의 하위 화면 주소. 목록은 하단 탭이다. 모두 로그인해야 쓰고, 이용 동의는 화면이 묻는다.
List<RouteBase> communityRoutes(SessionStore session) => [
  // 글 id보다 먼저 두어야 내 활동과 글쓰기가 글로 읽히지 않는다
  GoRoute(
    path: '/community/activity',
    builder: (_, state) => memberPage(
      session,
      GuestTab.community,
      CommunityActivityPage(tab: ActivityTab.of(state.uri.queryParameters['tab'])),
    ),
  ),
  GoRoute(path: '/community/notifications', redirect: (_, _) => '/community/activity'),
  GoRoute(
    path: '/community/write',
    builder: (_, state) {
      final query = state.uri.queryParameters;
      return memberPage(session, GuestTab.community, PostFormPage(space: query['space'], boardId: query['board']));
    },
  ),
  // 같이 하기의 글은 서버(GatherNotifier)가 알림에 넣는 주소다
  GoRoute(
    path: '/community/gather',
    builder: (_, state) => memberPage(
      session,
      GuestTab.gather,
      GatherPage(key: state.pageKey, type: GatherType.of(state.uri.queryParameters['type'])),
    ),
  ),
  GoRoute(
    path: '/community/gather/write',
    builder: (_, state) {
      final query = state.uri.queryParameters;
      return memberPage(
        session,
        GuestTab.gather,
        GatherFormPage(
          type: GatherType.of(query['type']),
          title: query['title'],
          until: DateTime.tryParse(query['until'] ?? ''),
        ),
      );
    },
  ),
  GoRoute(
    path: '/community/gather/:id',
    builder: (_, state) => memberPage(session, GuestTab.gather, GatheringPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/community/gather/:id/apply',
    builder: (_, state) => memberPage(session, GuestTab.gather, ApplyPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/community/gather/:id/pick',
    builder: (_, state) => memberPage(session, GuestTab.gather, PickPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/community/gather/:id/edit',
    builder: (_, state) => memberPage(session, GuestTab.gather, GatherEditPage(id: state.pathParameters['id']!)),
  ),
  // 공식 계정의 주소는 서버(OfficialNotices)가 알림에 넣는다
  GoRoute(
    path: '/community/accounts',
    builder: (_, _) => memberPage(session, GuestTab.community, const MyOfficialsPage()),
  ),
  GoRoute(
    path: '/community/accounts/:id',
    builder: (_, state) => memberPage(
      session,
      GuestTab.community,
      OfficialProfilePage(id: state.pathParameters['id']!, tab: state.uri.queryParameters['tab']),
    ),
  ),
  GoRoute(
    path: '/community/accounts/:id/operators',
    builder: (_, state) =>
        memberPage(session, GuestTab.community, OfficialOperatorsPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/community/accounts/:id/edit',
    builder: (_, state) => memberPage(session, GuestTab.community, OfficialEditPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/community/feed/new',
    builder: (_, state) => memberPage(session, GuestTab.community, FeedFormPage(picked: _pickedOf(state))),
  ),
  GoRoute(
    path: '/community/feed/:id',
    builder: (_, state) => memberPage(session, GuestTab.community, FeedPostPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/community/feed/:id/edit',
    builder: (_, state) => memberPage(session, GuestTab.community, FeedEditPage(id: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: '/community/stories/new',
    builder: (_, state) => memberPage(session, GuestTab.community, StoryFormPage(picked: _pickedOf(state))),
  ),
  // 아래로 끌어 닫을 때 뒤 화면이 비친다
  GoRoute(
    path: '/community/stories/:memberId',
    pageBuilder: (context, state) => CustomTransitionPage(
      key: state.pageKey,
      opaque: false,
      transitionDuration: AppMotion.of(context, AppMotion.normal),
      reverseTransitionDuration: AppMotion.of(context, AppMotion.fast),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      child: memberPage(
        session,
        GuestTab.community,
        StoryPage(memberId: state.pathParameters['memberId']!, storyId: state.uri.queryParameters['story']),
      ),
    ),
  ),
  GoRoute(
    path: '/community/:id',
    builder: (_, state) => memberPage(
      session,
      GuestTab.community,
      PostPage(id: state.pathParameters['id']!, justPosted: state.extra == true),
    ),
  ),
  GoRoute(
    path: '/community/:id/edit',
    builder: (_, state) => memberPage(session, GuestTab.community, PostFormPage(postId: state.pathParameters['id'])),
  ),
];

/// 앞 화면에서 고른 사진. 주소로 바로 열었으면 없다.
PickedUpload _pickedOf(GoRouterState state) => state.extra as PickedUpload? ?? (photos: const [], account: null);
