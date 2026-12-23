import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/dio_provider.dart';
import '../core/theme/app_haptics.dart';
import '../core/theme/app_size.dart';
import '../core/theme/app_space.dart';
import '../core/theme/drop_motion.dart';
import '../core/widgets/app_svg.dart';
import '../core/widgets/app_tab_bar.dart';
import '../core/widgets/line_icon.dart';
import '../core/widgets/search_button.dart';
import '../features/auth/domain/entities/avatar.dart';
import '../features/auth/presentation/providers/me_provider.dart';
import '../features/auth/presentation/widgets/avatar_image.dart';
import '../features/auth/presentation/widgets/avatar_sheet.dart';
import '../features/me/presentation/widgets/credit_battery.dart';
import '../features/notifications/presentation/widgets/notification_button.dart';

const _noticePath =
    'M4.8 9.6 17 6v12L4.8 14.4a1 1 0 0 1-.8-1v-2.8a1 1 0 0 1 .8-1zM7.5 15.2l.8 3.2a1.7 1.7 0 0 0 3.3-.8l-.3-1.3M20.5 10.2v3.6';
const _settingsPath =
    'M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6M10.3 3h3.4l.6 2.6 1.9 1.1 2.5-.8 1.7 3-1.9 1.8v2.6l1.9 1.8-1.7 3-2.5-.8-1.9 1.1'
    '-.6 2.6h-3.4l-.6-2.6-1.9-1.1-2.5.8-1.7-3 1.9-1.8v-2.6L3.6 8.9l1.7-3 2.5.8 1.9-1.1z';
const _menuPath = 'M5 7h14M5 12h14M5 17h14';
const _wordmarkLeast = 104.0; // 로고가 절반까지 줄어든 폭

/// 하단 탭의 화면들. 라우터의 갈래와 같은 순서이고, 가운데에는 검색 단추가 놓인다.
const places = [
  (path: '/', label: '홈', icon: 'assets/icons/home.svg'),
  (path: '/map', label: '지도', icon: 'assets/icons/map.svg'),
  (path: '/knowledge', label: '내 브레인', icon: 'assets/icons/knowledge.svg'),
  (path: '/me', label: '내 정보', icon: 'assets/icons/person.svg'),
];

/// 머리줄과 하단 탭. 로고와 공지는 홈에만 있고, 다른 탭은 화면 이름을 적는다. 남은 크레딧과 전체 메뉴는 어디서나 보인다.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  bool _searching = false;

  /// 이 화면 위에 열린 화면의 움직임.
  Animation<double>? _above;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final above = ModalRoute.of(context)!.secondaryAnimation;
    if (above == _above) return;
    _above?.removeStatusListener(_onAbove);
    _above = above?..addStatusListener(_onAbove);
  }

  @override
  void dispose() {
    _above?.removeStatusListener(_onAbove);
    super.dispose();
  }

  void _onAbove(AnimationStatus status) {
    if (_searching && status.isDismissed) setState(() => _searching = false);
  }

  void _search(Offset origin) {
    if (_searching) return;
    setState(() => _searching = true);
    context.push('/search', extra: origin);
  }

  // 로고 자리에는 내 캐릭터가 온다. 누르면 고를 수 있다
  Widget _logo() => Consumer(
    builder: (context, ref, _) {
      final loggedIn = ref.watch(sessionTokenProvider) != null;
      final me = ref.watch(meProvider);
      // 로그인이 바뀌어 다시 읽는 중이면 앞 학생의 캐릭터를 보이지 않는다
      final avatar = (me.isReloading ? null : me.value?.avatar) ?? Avatar.gate;
      return Semantics(
        button: true,
        label: '세종캠퍼스, 캐릭터 바꾸기',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => openAvatarSheet(context, loggedIn: loggedIn),
          // 좁은 화면에서는 로고가 줄어들고, 글자를 알아보기 어려울 만큼 좁으면 그림만 남는다
          child: LayoutBuilder(
            builder: (_, box) => FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpace.s10,
                children: [
                  AvatarImage(avatar, size: AppSize.avatarHeader),
                  if (box.maxWidth >= _wordmarkLeast) const AppSvg('assets/wordmark.svg', height: 18),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final branch = widget.shell.currentIndex;
    final scaffold = Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(left: AppSpace.s20),
          child: places[branch].path == '/'
              ? _logo()
              : Semantics(
                  header: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(places[branch].label, style: Theme.of(context).textTheme.headlineSmall),
                  ),
                ),
        ),
        actions: [
          const CreditBattery(),
          const NotificationButton(),
          if (places[branch].path == '/')
            IconButton(tooltip: '공지', onPressed: () => context.push('/notices'), icon: const LineIcon(_noticePath)),
          if (places[branch].path == '/me')
            IconButton(tooltip: '설정', onPressed: () => context.push('/settings'), icon: const LineIcon(_settingsPath)),
          IconButton(tooltip: '전체 메뉴', onPressed: () => context.push('/menu'), icon: const LineIcon(_menuPath)),
          const SizedBox(width: AppSpace.s8),
        ],
      ),
      body: widget.shell,
      bottomNavigationBar: AppTabBar(
        tabs: [for (final place in places) (label: place.label, icon: place.icon)],
        currentIndex: branch,
        onTap: (index) {
          AppHaptics.select();
          widget.shell.goBranch(index, initialLocation: index == branch);
        },
      ),
    );
    // 단추가 탭 줄 위로 솟아 있어, 솟은 부분도 눌리게 탭 줄 밖에 얹는다
    return Stack(
      children: [
        scaffold,
        Positioned(
          left: 0,
          right: 0,
          bottom: MediaQuery.paddingOf(context).bottom + AppTabBar.searchBottom,
          child: Center(
            // 검색 화면이 그려지기 시작한 뒤에 숨겨야 단추가 깜빡이지 않는다
            child: AnimatedBuilder(
              animation: _above!,
              builder: (_, _) =>
                  SearchButton(onOpen: _search, hidden: _searching && _above!.value > DropMotion.handOver),
            ),
          ),
        ),
      ],
    );
  }
}
