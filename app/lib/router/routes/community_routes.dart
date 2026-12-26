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
import '../../features/feed/presentation/photo_tools.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../member_page.dart';

/// 커뮤니티의 하위 화면 주소. 목록은 하단 탭이다. 모두 로그인해야 쓰고, 이용 동의는 화면이 묻는다.
List<RouteBase> communityRoutes(SessionStore session) => [
  // 글 id보다 먼저 두어야 내 활동과 글쓰기가 글로 읽히지 않는다
  GoRoute(
    path: '/community/activity',
    builder: (_, _) => memberPage(session, GuestTab.community, const CommunityActivityPage()),
  ),
  GoRoute(path: '/community/notifications', redirect: (_, _) => '/community/activity'),
  GoRoute(
    path: '/community/write',
    builder: (_, state) {
      final query = state.uri.queryParameters;
      return memberPage(session, GuestTab.community, PostFormPage(space: query['space'], boardId: query['board']));
    },
  ),
  GoRoute(
    path: '/community/feed/new',
    builder: (_, state) => memberPage(session, GuestTab.community, FeedFormPage(photos: _photosOf(state))),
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
    builder: (_, state) => memberPage(session, GuestTab.community, StoryFormPage(photo: _photosOf(state).firstOrNull)),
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
List<PhotoDraft> _photosOf(GoRouterState state) => state.extra as List<PhotoDraft>? ?? const [];
