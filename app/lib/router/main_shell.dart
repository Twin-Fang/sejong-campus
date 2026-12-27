import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/dio_provider.dart';
import '../core/theme/app_haptics.dart';
import '../core/theme/app_size.dart';
import '../core/theme/app_space.dart';
import '../core/widgets/app_tab_bar.dart';
import '../core/widgets/back_button.dart';
import '../core/widgets/edge_swipe_back.dart';
import '../core/widgets/line_icon.dart';
import '../core/widgets/notice_toast.dart';
import '../core/widgets/tab_scroll.dart';
import '../features/auth/domain/entities/avatar.dart';
import '../features/auth/presentation/providers/me_provider.dart';
import '../features/auth/presentation/widgets/avatar_sheet.dart';
import '../features/chat/presentation/providers/chat_rooms_provider.dart';
import '../features/chat/presentation/widgets/chat_button.dart';
import '../features/community/presentation/community_tab.dart';
import '../features/intro/presentation/widgets/gate_zoom.dart';
import '../features/me/presentation/providers/me_open_provider.dart';
import '../features/me/presentation/widgets/credit_coin.dart';
import '../features/menu/presentation/widgets/menu_button.dart';
import '../features/menu/presentation/widgets/new_menu_tip.dart';
import '../features/notifications/presentation/widgets/notification_button.dart';
import 'app_menu.dart';
import 'service_shell.dart';

const _settingsPath =
    'M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6M10.3 3h3.4l.6 2.6 1.9 1.1 2.5-.8 1.7 3-1.9 1.8v2.6l1.9 1.8-1.7 3-2.5-.8-1.9 1.1'
    '-.6 2.6h-3.4l-.6-2.6-1.9-1.1-2.5.8-1.7-3 1.9-1.8v-2.6L3.6 8.9l1.7-3 2.5.8 1.9-1.1z';

/// 머리줄과 하단 탭. 로고와 공지는 홈에만 있고, 다른 탭은 화면 이름을 적는다. 탭 안에서 하위 화면을 열면 뒤로 가기와 그 이름이 온다. 남은 크레딧은 홈에, 전체 메뉴는 어디서나 보인다. 커뮤니티의 머리줄은 그 화면이 그린다.
/// 커뮤니티에 들어가면 하단 메뉴가 커뮤니티의 것으로 바뀌고, ←로 들어오기 전 탭에 돌아간다.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.uri, required this.shell});

  /// 지금 탭의 주소. 위에 다른 화면을 띄워도 그대로다.
  final Uri uri;
  final StatefulNavigationShell shell;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  bool _searching = false;

  /// 커뮤니티에 들어오기 전의 갈래. 바로 연 링크면 홈이다.
  int _before = 0;

  @override
  void didUpdateWidget(MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final isIn = _isCommunity(widget);
    if (_isCommunity(oldWidget) == isIn) return;
    if (isIn) _before = oldWidget.shell.currentIndex;
    // 그리는 도중에는 알림을 띄울 수 없다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (isIn) {
        showMoveNotice(context, name: communityPlace.label, icon: communityPlace.icon);
      } else {
        showMoveNotice(context, name: homeName, icon: homeIcon, isReturn: true);
      }
    });
  }

  bool _isCommunity(MainShell shell) => places[shell.shell.currentIndex].path == CommunityTab.home.path;

  // ←, 가장자리 밀기, 기기의 뒤로 가기가 모두 이 길로 나간다
  void _leaveCommunity() {
    AppHaptics.select();
    widget.shell.goBranch(_before);
  }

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
    final inCommunity = _isCommunity(widget);
    final menu = menuOf(widget.uri, hasNewChat: inCommunity && (ref.watch(hasUnreadChatProvider).value ?? false));
    final scaffold = Scaffold(
      extendBody: true,
      appBar: inCommunity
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
                if (places[branch].path == '/') ...const [CreditCoin(), ChatButton(), NotificationButton()]
                // 내 정보의 하위 화면에서는 이름이 길어 자리를 비운다
                else if (subTitle == null)
                  const ChatButton(),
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
          : UncoveredMenu(
              child: AppTabBar(
                tabs: menu.tabs,
                currentIndex: menu.index,
                onTap: (index) {
                  AppHaptics.select();
                  if (index == menu.index) scrollToTop(context, tabScroll(menu.tabs[index].path));
                  if (inCommunity) {
                    context.go(menu.tabs[index].path);
                  } else {
                    // 커뮤니티는 언제나 첫 화면부터 연다
                    widget.shell.goBranch(
                      index,
                      initialLocation: index == branch || menu.tabs[index].path == CommunityTab.home.path,
                    );
                  }
                },
                onBack: inCommunity ? _leaveCommunity : null,
                onSearch: _search,
              ),
            ),
    );
    return PopScope(
      canPop: !inCommunity,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leaveCommunity();
      },
      child: EdgeSwipeBack(enabled: inCommunity, child: scaffold),
    );
  }
}
