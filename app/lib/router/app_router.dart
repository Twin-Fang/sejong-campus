import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/dio_provider.dart';
import '../core/network/session_store.dart';
import '../features/auth/domain/entities/signup_draft.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/onboarding_page.dart';
import '../features/campus_map/presentation/pages/map_page.dart';
import '../features/classroom/presentation/pages/classrooms_page.dart';
import '../features/classroom/presentation/pages/reservation_page.dart';
import '../features/classroom/presentation/pages/reservations_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/knowledge/presentation/pages/knowledge_page.dart';
import '../features/me/presentation/pages/me_page.dart';
import '../features/notice/presentation/pages/notice_detail_page.dart';
import '../features/notice/presentation/pages/notice_list_page.dart';
import '../features/saves/presentation/pages/saved_page.dart';
import '../features/search/presentation/pages/search_page.dart';
import 'locations.dart';
import 'main_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionStoreProvider);
  // 로그인이 풀릴 때만 다시 따진다. 로그인할 때도 따지면 떠 있던 로그인 화면이 새로 만들어져 다음 화면으로 가지 못한다
  final loggedOut = ValueNotifier(0);
  void onSessionChange() {
    if (!session.isLoggedIn) loggedOut.value++;
  }

  session.addListener(onSessionChange);
  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: loggedOut,
    redirect: (_, state) =>
        !session.isLoggedIn && requiresLogin(state.uri.path) ? loginLocation(state.uri.toString()) : null,
    routes: [
      StatefulShellRoute.indexedStack(
        pageBuilder: (_, state, shell) => NoTransitionPage(
          key: state.pageKey,
          child: MainShell(shell: shell),
        ),
        // 첫 갈래는 홈이고, 그 뒤는 하단 탭(places)과 같은 순서다
        branches: [
          _tab(session, '/', (_) => const HomePage()),
          _tab(session, '/search', (state) => SearchPage(question: state.uri.queryParameters['q'])),
          _tab(session, '/map', (state) => MapPage(building: state.uri.queryParameters['building'])),
          _tab(session, '/knowledge', (_) => const KnowledgePage()),
          _tab(session, '/saved', (_) => const SavedPage()),
          _tab(session, '/me', (state) => MePage(edit: state.uri.queryParameters['edit'])),
        ],
      ),
      GoRoute(path: '/notices', builder: (_, _) => const NoticeListPage()),
      GoRoute(
        path: '/notices/:id',
        builder: (_, state) => NoticeDetailPage(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/classrooms',
        builder: (_, state) => ClassroomsPage(building: state.uri.queryParameters['building']),
      ),
      GoRoute(path: '/classrooms/reservations', builder: (_, _) => const ReservationsPage()),
      GoRoute(
        path: '/classrooms/reservations/:number',
        builder: (_, state) => ReservationPage(number: state.pathParameters['number']!),
      ),
      GoRoute(
        path: '/classrooms/reservations/:number/done',
        builder: (_, state) => ReservationPage(number: state.pathParameters['number']!, justReserved: true),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: LoginPage(from: state.uri.queryParameters['from']),
        ),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, state) =>
            OnboardingPage(draft: state.extra as SignupDraft?, from: state.uri.queryParameters['from']),
      ),
    ],
  );
  ref.onDispose(() {
    session.removeListener(onSessionChange);
    router.dispose();
    loggedOut.dispose();
  });
  return router;
});

// 탭의 첫 화면은 움직임 없이 바뀐다. 로그인이 바뀌면 화면을 새로 만들어 앞 학생이 보던 상태를 남기지 않는다
StatefulShellBranch _tab(SessionStore session, String path, Widget Function(GoRouterState state) page) {
  return StatefulShellBranch(
    routes: [
      GoRoute(
        path: path,
        pageBuilder: (_, state) => NoTransitionPage(
          key: state.pageKey,
          child: ListenableBuilder(
            listenable: session,
            builder: (_, _) => KeyedSubtree(key: ValueKey(session.token), child: page(state)),
          ),
        ),
      ),
    ],
  );
}
