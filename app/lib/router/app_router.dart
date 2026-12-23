import 'package:go_router/go_router.dart';

import '../core/widgets/message_view.dart';
import '../features/notice/presentation/pages/notice_list_page.dart';
import 'main_shell.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => MainShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/', builder: (_, _) => const NoticeListPage())],
        ),
        for (final place in places)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: place.path,
                // 화면이 생기면 이 안내를 그 기능의 page로 바꾼다
                builder: (_, _) => MessageView(message: '${place.label} 화면을 준비하고 있어요.'),
              ),
            ],
          ),
      ],
    ),
  ],
);
