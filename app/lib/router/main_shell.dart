import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/dio_provider.dart';
import '../core/widgets/app_svg.dart';
import '../core/widgets/app_tab_bar.dart';
import 'locations.dart';

/// 하단 탭의 화면들. 주소와 이름은 웹(web/components/Nav.tsx)과 같다.
const places = [
  (path: '/search', label: '질문', icon: 'assets/icons/search.svg'),
  (path: '/map', label: '관심 지도', icon: 'assets/icons/map.svg'),
  (path: '/knowledge', label: '내 지식', icon: 'assets/icons/knowledge.svg'),
  (path: '/saved', label: '저장', icon: 'assets/icons/bookmark.svg'),
  (path: '/me', label: '내 정보', icon: 'assets/icons/person.svg'),
];

/// 머리줄과 하단 탭. 0번 갈래는 홈이고 탭은 1번부터다. 홈은 웹처럼 로고를 눌러 간다.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionStoreProvider);
    final branch = shell.currentIndex;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Semantics(
          button: true,
          label: '세종캠퍼스 홈',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => shell.goBranch(0, initialLocation: true),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 10,
              children: [AppSvg('assets/logo.svg', height: 28), AppSvg('assets/wordmark.svg', height: 18)],
            ),
          ),
        ),
        actions: [
          ListenableBuilder(
            listenable: session,
            builder: (context, _) => session.isLoggedIn
                ? const SizedBox.shrink()
                : TextButton(
                    onPressed: () => context.push(loginLocation()),
                    child: Text('로그인', style: Theme.of(context).textTheme.labelLarge),
                  ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: shell,
      bottomNavigationBar: AppTabBar(
        tabs: [for (final place in places) (label: place.label, icon: place.icon)],
        currentIndex: branch == 0 ? null : branch - 1,
        onTap: (index) {
          final path = places[index].path;
          // 보던 화면 위에 로그인을 띄워서, 뒤로 가면 보던 화면으로 돌아온다
          if (!session.isLoggedIn && requiresLogin(path)) {
            context.push(loginLocation(path));
            return;
          }
          shell.goBranch(index + 1, initialLocation: index + 1 == branch);
        },
      ),
    );
  }
}
