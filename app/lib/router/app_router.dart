import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/dio_provider.dart';
import '../core/network/session_store.dart';
import '../core/settings/app_settings.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/onboarding_page.dart';
import '../features/campus_map/presentation/pages/map_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/intro/presentation/pages/intro_page.dart';
import '../features/intro/presentation/widgets/guest_view.dart';
import '../features/knowledge/presentation/pages/knowledge_page.dart';
import '../features/me/presentation/pages/me_page.dart';
import '../features/notice/presentation/pages/notice_detail_page.dart';
import '../features/notice/presentation/pages/notice_list_page.dart';
import '../features/saves/presentation/pages/saved_page.dart';
import '../features/search/presentation/pages/search_page.dart';
import '../features/settings/presentation/pages/notification_settings_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';
import 'main_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionStoreProvider);
  final router = GoRouter(
    initialLocation: ref.watch(appSettingsProvider).introSeen ? '/' : '/intro',
    routes: [
      StatefulShellRoute.indexedStack(
        pageBuilder: (_, state, shell) => NoTransitionPage(
          key: state.pageKey,
          child: MainShell(shell: shell),
        ),
        // 첫 갈래는 홈이고, 그 뒤는 하단 탭(places)과 같은 순서다
        branches: [
          _tab(session, '/', (_) => const HomePage()),
          _tab(
            session,
            '/search',
            (state) => SearchPage(question: state.uri.queryParameters['q']),
            guest: GuestTab.search,
          ),
          _tab(session, '/map', (state) => MapPage(building: state.uri.queryParameters['building'])),
          _tab(session, '/knowledge', (_) => const KnowledgePage(), guest: GuestTab.knowledge),
          _tab(session, '/saved', (_) => const SavedPage(), guest: GuestTab.saved),
          _tab(session, '/me', (state) => MePage(edit: state.uri.queryParameters['edit']), guest: GuestTab.me),
        ],
      ),
      GoRoute(path: '/notices', builder: (_, _) => const NoticeListPage()),
      GoRoute(
        path: '/notices/:id',
        builder: (_, state) => NoticeDetailPage(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: LoginPage(from: state.uri.queryParameters['from'], onLoggedIn: state.extra as VoidCallback?),
        ),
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
      GoRoute(path: '/intro', builder: (_, _) => const IntroPage()),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsPage(),
        routes: [GoRoute(path: 'notifications', builder: (_, _) => const NotificationSettingsPage())],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

// 탭의 첫 화면은 움직임 없이 바뀐다. 로그인이 바뀌면 화면을 새로 만들어 앞 학생이 보던 상태를 남기지 않는다
// [guest]가 있으면 로그인해야 쓰는 탭이고, 로그인 전에는 그 예시를 보인다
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
          child: ListenableBuilder(
            listenable: session,
            builder: (_, _) => KeyedSubtree(
              key: ValueKey(session.token),
              child: guest != null && !session.isLoggedIn ? GuestView(guest) : page(state),
            ),
          ),
        ),
      ),
    ],
  );
}
