import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/analytics/screen_analytics.dart';
import '../core/network/dio_provider.dart';
import '../core/network/session_store.dart';
import '../core/settings/app_settings.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/drop_motion.dart';
import '../core/widgets/back_scaffold.dart';
import '../core/widgets/edge_swipe_back.dart';
import '../core/widgets/swipe_back_page.dart';
import '../core/widgets/message_view.dart';
import '../core/widgets/solid_scenes.dart';
import '../core/widgets/tab_scroll.dart';
import '../features/ai_connect/presentation/pages/ai_connect_page.dart';
import '../features/app_admin/presentation/admin_lock.dart';
import '../features/app_admin/presentation/providers/admin_providers.dart';
import '../features/auth/presentation/pages/invite_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/onboarding_page.dart';
import '../features/community/presentation/community_tab.dart';
import '../features/community/presentation/pages/community_hub_page.dart';
import '../features/campus_map/presentation/pages/map_page.dart';
import '../features/classroom/presentation/pages/classrooms_page.dart';
import '../features/classroom/presentation/pages/reservation_page.dart';
import '../features/classroom/presentation/pages/reservations_page.dart';
import '../features/document/presentation/pages/document_page.dart';
import '../features/feed/presentation/pages/member_profile_page.dart';
import '../features/home/presentation/pages/home_edit_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/home/presentation/widgets/calendar_section.dart';
import '../features/inquiry/presentation/last_screen.dart';
import '../features/intro/presentation/pages/intro_page.dart';
import '../features/intro/presentation/widgets/guest_view.dart';
import '../features/knowledge/presentation/pages/knowledge_page.dart';
import '../features/me/presentation/pages/me_page.dart';
import '../features/menu/presentation/pages/menu_page.dart';
import '../features/notice/domain/entities/notice_category.dart';
import '../features/notice/presentation/pages/notice_detail_page.dart';
import '../features/notice/presentation/pages/notice_list_page.dart';
import '../features/notifications/presentation/pages/notification_detail_page.dart';
import '../features/notifications/presentation/pages/notifications_page.dart';
import '../features/popup_notice/presentation/widgets/popup_notice_host.dart';
import '../features/reading_room/presentation/pages/reading_room_page.dart';
import '../features/reading_room/presentation/pages/reading_rooms_page.dart';
import '../features/saves/presentation/pages/saved_page.dart';
import '../features/search/presentation/pages/search_page.dart';
import '../features/settings/presentation/pages/notification_domain_page.dart';
import '../features/settings/presentation/pages/notification_settings_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';
import '../features/space/domain/entities/space.dart';
import '../features/space/presentation/pages/space_page.dart';
import '../features/study/presentation/pages/study_page.dart';
import 'main_shell.dart';
import 'member_page.dart';
import 'routes/admin_routes.dart';
import 'routes/campus_routes.dart';
import 'routes/chat_routes.dart';
import 'routes/clubs_routes.dart';
import 'routes/community_routes.dart';
import 'routes/course_routes.dart';
import 'routes/exams_routes.dart';
import 'routes/event_routes.dart';
import 'routes/friend_routes.dart';
import 'routes/game_routes.dart';
import 'routes/quiz_routes.dart';
import 'routes/inquiry_routes.dart';
import 'routes/market_routes.dart';
import 'routes/meet_routes.dart';
import 'routes/promotion_routes.dart';
import 'routes/reviews_routes.dart';
import 'routes/shop_routes.dart';
import 'routes/showcases_routes.dart';
import 'routes/student_news_routes.dart';
import 'routes/emoticon_routes.dart';
import 'routes/study_routes.dart';
import 'routes/timetable_routes.dart';
import 'routes/todo_routes.dart';

const _notFoundPath = '/not-found';

final appRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionStoreProvider);
  final adminLock = ref.watch(adminLockProvider);
  final router = GoRouter(
    initialLocation: ref.watch(appSettingsProvider).introSeen ? '/' : '/intro',
    // 앱을 켠 링크는 InviteLinks가 첫 화면 위에 연다
    overridePlatformDefaultLocation: true,
    // errorBuilder의 화면에서는 기기의 뒤로 가기가 듣지 않고 앱이 닫혀 따로 둔 화면으로 보낸다
    onException: (_, _, router) => router.go(_notFoundPath),
    routes: [
      StatefulShellRoute(
        navigatorContainerBuilder: (_, shell, children) =>
            ShellBranches(current: shell.currentIndex, children: children),
        pageBuilder: (_, state, shell) => NoTransitionPage(
          key: state.pageKey,
          child: PopupNoticeHost(
            atHome: shell.currentIndex == 0,
            child: MainShell(uri: state.uri, shell: shell),
          ),
        ),
        // 하단 탭(places)과 같은 순서다
        branches: [
          _tab(session, '/', (_) => const HomePage()),
          _tab(session, '/study', (_) => const StudyPage()),
          _tab(session, '/community', (state) {
            final query = state.uri.queryParameters;
            return CommunityHubPage(tab: CommunityTab.of(state.uri), space: query['space'], boardId: query['board']);
          }),
          _tab(session, '/me', (state) => MePage(edit: state.uri.queryParameters['edit']), guest: GuestTab.me),
        ],
      ),
      GoRoute(
        path: '/map',
        builder: (_, state) => BackScaffold(
          title: '지도',
          body: MapPage(building: state.uri.queryParameters['building']),
        ),
      ),
      GoRoute(
        path: '/knowledge',
        builder: (_, _) =>
            memberPage(session, GuestTab.knowledge, const BackScaffold(title: '내 브레인', body: KnowledgePage())),
      ),
      // 하단 메뉴의 질문 단추에서 물결이 퍼지며 열린다. 움직임은 화면(SearchReveal)이 그린다
      GoRoute(
        path: '/search',
        pageBuilder: (context, state) => SwipeBackPage(
          key: state.pageKey,
          duration: AppMotion.of(context, DropMotion.open),
          reverseDuration: AppMotion.of(context, DropMotion.close),
          child: EdgeSwipeBack(
            child: SearchPage(origin: state.extra as Offset?, question: state.uri.queryParameters['q']),
          ),
        ),
      ),
      GoRoute(path: '/menu', builder: (_, _) => const MenuPage()),
      GoRoute(path: '/home/edit', builder: (_, _) => memberPage(session, GuestTab.me, const HomeEditPage())),
      // 홈의 학사일정 구역만 따로 보인다. 다른 화면에서 보고 돌아올 수 있다
      GoRoute(
        path: '/calendar',
        builder: (_, _) => const BackScaffold(body: SingleChildScrollView(child: CalendarSection())),
      ),
      GoRoute(path: '/saved', builder: (_, _) => memberPage(session, GuestTab.saved, const SavedPage())),
      GoRoute(
        path: '/notices',
        builder: (_, state) => NoticeListPage(
          category: state.extra as NoticeCategory?,
          isStudent: state.uri.queryParameters['tab'] == 'student',
        ),
      ),
      GoRoute(
        path: '/notices/:id',
        builder: (_, state) => NoticeDetailPage(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => memberPage(session, GuestTab.notifications, const NotificationsPage()),
      ),
      GoRoute(
        path: '/notifications/:id',
        builder: (_, state) =>
            memberPage(session, GuestTab.notifications, NotificationDetailPage(id: state.pathParameters['id']!)),
      ),
      GoRoute(path: '/reading-rooms', builder: (_, _) => const ReadingRoomsPage()),
      GoRoute(
        path: '/reading-rooms/:id',
        builder: (_, state) => ReadingRoomPage(id: int.tryParse(state.pathParameters['id']!) ?? 0),
      ),
      GoRoute(
        path: '/classrooms',
        builder: (_, state) => ClassroomsPage(building: state.uri.queryParameters['building']),
      ),
      GoRoute(
        path: '/classrooms/study',
        builder: (_, _) => const SpacePage(key: ValueKey(SpaceKind.study), kind: SpaceKind.study),
      ),
      GoRoute(
        path: '/classrooms/lounge',
        builder: (_, _) => const SpacePage(key: ValueKey(SpaceKind.lounge), kind: SpaceKind.lounge),
      ),
      GoRoute(
        path: '/classrooms/reservations',
        builder: (_, _) => memberPage(session, GuestTab.classrooms, const ReservationsPage()),
      ),
      GoRoute(
        path: '/classrooms/reservations/:number',
        builder: (_, state) =>
            memberPage(session, GuestTab.classrooms, ReservationPage(number: state.pathParameters['number']!)),
      ),
      GoRoute(
        path: '/classrooms/reservations/:number/done',
        builder: (_, state) => memberPage(
          session,
          GuestTab.classrooms,
          ReservationPage(number: state.pathParameters['number']!, justReserved: true),
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (_, state) =>
            LoginPage(from: state.uri.queryParameters['from'], onLoggedIn: state.extra as VoidCallback?),
      ),
      // 친구가 보낸 초대 링크의 주소다
      GoRoute(
        path: '/invite',
        builder: (_, state) => InvitePage(code: state.uri.queryParameters['code'] ?? ''),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, state) {
          final extra = state.extra as OnboardingExtra?;
          return OnboardingPage(
            draft: extra?.draft,
            from: state.uri.queryParameters['from'],
            onLoggedIn: extra?.onLoggedIn,
          );
        },
      ),
      GoRoute(
        path: '/members/:id',
        builder: (_, state) => MemberProfilePage(memberId: state.pathParameters['id']!),
      ),
      ...clubRoutes(session),
      ...examRoutes(session),
      ...reviewRoutes(session),
      ...marketRoutes(session),
      ...chatRoutes(session),
      ...courseRoutes(session),
      ...friendRoutes(session),
      ...meetRoutes(session),
      ...gameRoutes(session),
      ...quizRoutes(session),
      ...eventRoutes(session),
      ...promotionRoutes(session),
      ...todoRoutes(session),
      ...shopRoutes(session),
      ...communityRoutes(session),
      ...timetableRoutes(session),
      ...campusRoutes(session),
      ...studyRoutes(session),
      ...showcaseRoutes(session),
      ...studentNewsRoutes(session),
      ...emoticonRoutes(session),
      // 게시된 문서와 같은 이름이다
      for (final name in const ['terms', 'privacy', 'account-deletion', 'support'])
        GoRoute(
          path: '/$name',
          builder: (_, _) => DocumentPage(name: name),
        ),
      ...inquiryRoutes(session),
      ...adminRoutes(adminLock),
      GoRoute(
        path: _notFoundPath,
        builder: (context, _) => BackScaffold(
          body: MessageView(
            scene: SolidScene.lost,
            title: '화면을 찾지 못했어요',
            message: '주소를 다시 확인하거나 홈에서 시작해 보세요.',
            actionLabel: '홈으로 가기',
            onAction: () => context.go('/'),
          ),
        ),
      ),
      GoRoute(path: '/intro', builder: (_, _) => const IntroPage()),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsPage(),
        routes: [
          GoRoute(path: 'ai', builder: (_, _) => memberPage(session, GuestTab.aiConnect, const AiConnectPage())),
          GoRoute(
            path: 'notifications',
            builder: (_, _) => memberPage(session, GuestTab.notificationSettings, const NotificationSettingsPage()),
            routes: [
              GoRoute(
                path: ':domain',
                builder: (_, state) => memberPage(
                  session,
                  GuestTab.notificationSettings,
                  NotificationDomainPage(code: state.pathParameters['domain']!),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  final delegate = router.routerDelegate;
  final analytics = ref.watch(screenAnalyticsProvider);
  delegate.addListener(() {
    final path = delegate.currentConfiguration.lastOrNull?.matchedLocation;
    if (path != null) rememberScreen(path);
    adminLock.isInside = path != null && isAdminPath(path);
    final shown = _shownIn(delegate.currentConfiguration);
    if (shown != null) analytics.showRoute(_routeOf(shown), shown.uri.path);
  });
  ref.onDispose(router.dispose);
  return router;
});

/// 맨 위에 보이는 화면의 주소. 위에 띄운 화면의 주소는 그 화면이 따로 갖는다.
RouteMatchList? _shownIn(RouteMatchList matches) {
  final last = matches.lastOrNull;
  if (last == null) return null;
  return last is ImperativeRouteMatch ? last.matches : matches;
}

/// 이용 통계에 남길 주소의 틀. 커뮤니티는 주소의 tab으로 화면이 나뉘어 함께 적는다.
String _routeOf(RouteMatchList shown) =>
    shown.fullPath == CommunityTab.home.path ? CommunityTab.of(shown.uri).path : shown.fullPath;

// 탭의 첫 화면은 움직임 없이 바뀐다
StatefulShellBranch _tab(
  SessionStore session,
  String path,
  Widget Function(GoRouterState state) page, {
  GuestTab? guest,
}) {
  return StatefulShellBranch(
    routes: [
      GoRoute(
        path: path,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: PrimaryScrollController(
            controller: tabScroll(path),
            child: tabPage(session, page(state), guest: guest),
          ),
        ),
      ),
    ],
  );
}
