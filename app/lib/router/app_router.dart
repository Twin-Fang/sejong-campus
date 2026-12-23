import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/dio_provider.dart';
import '../features/auth/domain/entities/signup_draft.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/onboarding_page.dart';
import '../features/campus_map/presentation/pages/map_page.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/knowledge/presentation/pages/knowledge_page.dart';
import '../features/me/presentation/pages/me_page.dart';
import '../features/notice/presentation/pages/notice_detail_page.dart';
import '../features/saves/presentation/pages/saved_page.dart';
import '../features/search/presentation/pages/search_page.dart';
import 'locations.dart';
import 'main_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionStoreProvider);
  final router = GoRouter(
    initialLocation: '/',
    // 로그인이 풀리면 보고 있던 화면에서 바로 다시 따진다
    refreshListenable: session,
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
          _tab('/', (_) => const HomePage()),
          _tab('/search', (state) => SearchPage(question: state.uri.queryParameters['q'])),
          _tab('/map', (state) => MapPage(building: state.uri.queryParameters['building'])),
          _tab('/knowledge', (_) => const KnowledgePage()),
          _tab('/saved', (_) => const SavedPage()),
          _tab('/me', (_) => const MePage()),
        ],
      ),
      GoRoute(
        path: '/notices/:id',
        builder: (_, state) => NoticeDetailPage(id: state.pathParameters['id']!),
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
  ref.onDispose(router.dispose);
  return router;
});

// 탭의 첫 화면은 움직임 없이 바뀐다
StatefulShellBranch _tab(String path, Widget Function(GoRouterState state) page) {
  return StatefulShellBranch(
    routes: [
      GoRoute(
        path: path,
        pageBuilder: (_, state) => NoTransitionPage(key: state.pageKey, child: page(state)),
      ),
    ],
  );
}
