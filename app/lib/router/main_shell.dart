import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_space.dart';
import '../core/theme/app_haptics.dart';
import '../core/widgets/app_svg.dart';
import '../core/widgets/app_tab_bar.dart';
import '../core/widgets/line_icon.dart';

const _noticePath = 'M4 10v4h3l7 4V6l-7 4zM17.5 9.5a3.5 3.5 0 0 1 0 5';
const _settingsPath =
    'M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6M10.3 3h3.4l.6 2.6 1.9 1.1 2.5-.8 1.7 3-1.9 1.8v2.6l1.9 1.8-1.7 3-2.5-.8-1.9 1.1'
    '-.6 2.6h-3.4l-.6-2.6-1.9-1.1-2.5.8-1.7-3 1.9-1.8v-2.6L3.6 8.9l1.7-3 2.5.8 1.9-1.1z';

/// 하단 탭의 화면들. 주소와 이름은 웹(web/components/Nav.tsx)과 같다.
const places = [
  (path: '/search', label: '질문', icon: 'assets/icons/search.svg'),
  (path: '/map', label: '관심 지도', icon: 'assets/icons/map.svg'),
  (path: '/knowledge', label: '내 지식', icon: 'assets/icons/knowledge.svg'),
  (path: '/saved', label: '저장', icon: 'assets/icons/bookmark.svg'),
  (path: '/me', label: '내 정보', icon: 'assets/icons/person.svg'),
];

/// 머리줄과 하단 탭. 0번 갈래는 홈이고 탭은 1번부터다. 홈은 웹처럼 로고를 눌러 간다.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final branch = shell.currentIndex;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpace.s20,
        title: Semantics(
          button: true,
          label: '세종캠퍼스 홈',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => shell.goBranch(0, initialLocation: true),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpace.s10,
              children: [AppSvg('assets/logo.svg', height: 28), AppSvg('assets/wordmark.svg', height: 18)],
            ),
          ),
        ),
        actions: [
          IconButton(tooltip: '공지', onPressed: () => context.push('/notices'), icon: const LineIcon(_noticePath)),
          if (branch > 0 && places[branch - 1].path == '/me')
            IconButton(tooltip: '설정', onPressed: () => context.push('/settings'), icon: const LineIcon(_settingsPath)),
          const SizedBox(width: AppSpace.s8),
        ],
      ),
      body: shell,
      bottomNavigationBar: AppTabBar(
        tabs: [for (final place in places) (label: place.label, icon: place.icon)],
        currentIndex: branch == 0 ? null : branch - 1,
        onTap: (index) {
          AppHaptics.select();
          shell.goBranch(index + 1, initialLocation: index + 1 == branch);
        },
      ),
    );
  }
}
