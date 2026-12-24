import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/dio_provider.dart';
import '../core/theme/app_haptics.dart';
import '../core/theme/app_size.dart';
import '../core/theme/app_space.dart';
import '../core/widgets/app_tab_bar.dart';
import '../core/widgets/back_button.dart';
import '../core/widgets/line_icon.dart';
import '../features/auth/domain/entities/avatar.dart';
import '../features/auth/presentation/providers/me_provider.dart';
import '../features/auth/presentation/widgets/avatar_sheet.dart';
import '../features/intro/presentation/widgets/gate_zoom.dart';
import '../features/me/presentation/providers/me_open_provider.dart';
import '../features/me/presentation/widgets/credit_coin.dart';
import '../features/menu/presentation/widgets/menu_button.dart';
import '../features/menu/presentation/widgets/new_menu_tip.dart';
import '../features/notifications/presentation/widgets/notification_button.dart';

const _settingsPath =
    'M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6M10.3 3h3.4l.6 2.6 1.9 1.1 2.5-.8 1.7 3-1.9 1.8v2.6l1.9 1.8-1.7 3-2.5-.8-1.9 1.1'
    '-.6 2.6h-3.4l-.6-2.6-1.9-1.1-2.5.8-1.7-3 1.9-1.8v-2.6L3.6 8.9l1.7-3 2.5.8 1.9-1.1z';

/// 하단 탭의 화면들. 라우터의 갈래와 같은 순서이고, 오른쪽에 질문 단추가 따로 놓인다.
const places = [
  (path: '/', label: '홈', icon: 'assets/icons/home.svg'),
  (path: '/study', label: '수업', icon: 'assets/icons/timetable.svg'),
  (path: '/community', label: '커뮤니티', icon: 'assets/icons/community.svg'),
  (path: '/me', label: '내 정보', icon: 'assets/icons/person.svg'),
];

/// 머리줄과 하단 탭. 로고와 공지는 홈에만 있고, 다른 탭은 화면 이름을 적는다. 탭 안에서 하위 화면을 열면 뒤로 가기와 그 이름이 온다. 남은 크레딧은 홈에, 전체 메뉴는 어디서나 보인다. 커뮤니티의 머리줄은 그 화면이 그린다.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  bool _searching = false;

  // 질문 화면이 열려 있는 동안 두 번 열리지 않게 한다
  Future<void> _search(Offset origin) async {
    if (_searching) return;
    _searching = true;
    AppHaptics.light();
    await context.push('/search', extra: origin);
    _searching = false;
  }

  // 로고 자리에는 내 캐릭터 그림만 온다. 누르면 고를 수 있다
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
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
            // 그림의 바탕이 흰색이라 어두운 화면에서 모서리가 각지지 않게 둥글린다
            // 첫 소개에서 넘어오는 동안에는 정문 그림이 이 자리를 덮는다
            child: ValueListenableBuilder(
              key: homeLogoKey,
              valueListenable: gateZoom,
              builder: (_, from, logo) => Opacity(opacity: from == null ? 1 : 0, child: logo),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSize.avatarHeader * AppSize.avatarRadius),
                child: Image.asset(
                  avatar.asset,
                  width: AppSize.avatarHeader,
                  height: AppSize.avatarHeader,
                  // 그림 바탕이 254라 흰 머리줄에서 옅은 네모로 비쳐 1만 밝힌다
                  color: const Color(0xFF010101),
                  colorBlendMode: BlendMode.plus,
                  excludeFromSemantics: true,
                ),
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
    final open = places[branch].path == '/me' ? ref.watch(meOpenProvider) : null;
    final subTitle = open?.editing?.title ?? open?.view?.title;
    final headline = Theme.of(context).textTheme.headlineSmall;
    return Scaffold(
      extendBody: true,
      appBar: places[branch].path == '/community'
          ? null
          : AppBar(
              leading: subTitle == null ? null : AppBackButton(onPressed: ref.read(meOpenProvider.notifier).close),
              titleSpacing: 0,
              title: subTitle != null
                  ? Semantics(header: true, child: Text(subTitle, style: headline))
                  : Padding(
                      padding: const EdgeInsets.only(left: AppSpace.s20),
                      child: places[branch].path == '/'
                          ? _logo()
                          : Semantics(
                              header: true,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(places[branch].label, style: headline),
                              ),
                            ),
                    ),
              actions: [
                if (places[branch].path == '/') ...const [CreditCoin(), NotificationButton()],
                if (places[branch].path == '/me')
                  IconButton(
                    tooltip: '설정',
                    onPressed: () => context.push('/settings'),
                    icon: const LineIcon(_settingsPath),
                  ),
                places[branch].path == '/' ? const NewMenuTip(child: MenuButton()) : const MenuButton(),
              ],
            ),
      body: widget.shell,
      // 내 정보의 하위 화면은 아래에 버튼이 있어 메뉴를 치운다
      bottomNavigationBar: subTitle != null
          ? null
          : AppTabBar(
              tabs: [for (final place in places) (label: place.label, icon: place.icon, isNew: false)],
              currentIndex: branch,
              onTap: (index) {
                AppHaptics.select();
                widget.shell.goBranch(index, initialLocation: index == branch);
              },
              onSearch: _search,
            ),
    );
  }
}
