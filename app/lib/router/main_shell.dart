import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/network/dio_provider.dart';
import '../core/theme/app_haptics.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_size.dart';
import '../core/theme/app_space.dart';
import '../core/widgets/app_tab_bar.dart';
import '../core/widgets/back_button.dart';
import '../core/widgets/line_icon.dart';
import '../core/widgets/notice_toast.dart';
import '../core/widgets/swipe_back_page.dart';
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

/// 머리줄([_Header])과 하단 탭. 로고와 공지는 홈에만 있고, 다른 탭은 화면 이름을 적는다. 탭 안에서 하위 화면을 열면 뒤로 가기와 그 이름이 온다. 남은 크레딧은 홈에, 전체 메뉴는 어디서나 보인다. 커뮤니티의 머리줄은 그 화면이 그린다.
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

  // ←와 기기의 뒤로 가기, 가장자리 밀기가 모두 이 길로 나간다
  void _leaveCommunity() {
    AppHaptics.select();
    widget.shell.goBranch(_before);
  }

  // 질문 화면이 열려 있는 동안 두 번 열리지 않게 한다. go로 떠나면 push가 끝나지 않아 push를 기다려 막지 않는다
  void _search(Offset origin) {
    if (!ModalRoute.of(context)!.isCurrent) return;
    AppHaptics.light();
    context.push('/search', extra: origin);
  }

  @override
  Widget build(BuildContext context) {
    final branch = widget.shell.currentIndex;
    final open = places[branch].path == '/me' ? ref.watch(meOpenProvider) : null;
    final isDetail = open?.editing != null || open?.view != null;
    final inCommunity = _isCommunity(widget);
    final menu = menuOf(widget.uri, hasNewChat: inCommunity && (ref.watch(hasUnreadChatProvider).value ?? false));
    final scaffold = Scaffold(
      extendBody: true,
      body: widget.shell,
      // 내 정보의 하위 화면은 아래에 버튼이 있어 메뉴를 치운다
      bottomNavigationBar: isDetail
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
      child: scaffold,
    );
  }
}

/// 갈래마다의 머리줄.
class _Header extends ConsumerWidget implements PreferredSizeWidget {
  const _Header({required this.branch, required this.isCurrent});

  final int branch;

  /// 커뮤니티를 미는 동안 뒤에 깔린 갈래면 거짓이다. 말풍선은 맨 위에 그려져 그때는 띄우지 않는다.
  final bool isCurrent;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  // 로고 자리에는 내 캐릭터 그림만 온다. 누르면 고를 수 있다
  Widget _logo() => Consumer(
    builder: (context, ref, _) {
      final loggedIn = ref.watch(sessionTokenProvider) != null;
      final me = ref.watch(meProvider);
      // 로그인이 바뀌어 다시 읽는 중이면 앞 학생의 캐릭터를 보이지 않는다
      final avatar = (me.isReloading ? null : me.value?.avatar.character) ?? Avatar.gate;
      return Semantics(
        button: true,
        label: '세종캠퍼스, 사진이나 캐릭터 바꾸기',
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
  Widget build(BuildContext context, WidgetRef ref) {
    final open = places[branch].path == '/me' ? ref.watch(meOpenProvider) : null;
    final subTitle = open?.editing?.title ?? open?.view?.title;
    final headline = Theme.of(context).textTheme.headlineSmall;
    return AppBar(
      leading: subTitle == null ? null : AppBackButton(onPressed: () => leaveMeOpen(context, ref)),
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
          IconButton(tooltip: '설정', onPressed: () => context.push('/settings'), icon: const LineIcon(_settingsPath)),
        isCurrent && places[branch].path == '/' ? const NewMenuTip(child: MenuButton()) : const MenuButton(),
      ],
    );
  }
}

/// 본체의 갈래들. 지금 갈래만 보이고, 커뮤니티의 왼쪽 가장자리를 밀면 들어오기 전 갈래가 뒤에 깔린다.
class ShellBranches extends StatefulWidget {
  const ShellBranches({super.key, required this.current, required this.children});

  final int current;
  final List<Widget> children;

  @override
  State<ShellBranches> createState() => _ShellBranchesState();
}

class _ShellBranchesState extends State<ShellBranches> with SingleTickerProviderStateMixin {
  // iOS 기본 스와이프가 시작되는 너비와 뒤로 간다고 보는 속도(1초에 화면 폭의 몇 배)
  static const _edge = 20.0;
  static const _velocity = 1.0;

  static final _community = places.indexOf(communityPlace);

  /// 커뮤니티가 덮고 있는 정도. 1이면 다 덮었고 0이면 다 밀려났다.
  late final _cover = AnimationController(vsync: this, value: 1);
  late final _drag = HorizontalDragGestureRecognizer(debugOwner: this)
    ..onUpdate = _onUpdate
    ..onEnd = _onEnd
    ..onCancel = _return;

  @override
  void didUpdateWidget(ShellBranches oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.current != oldWidget.current) _cover.value = 1;
  }

  @override
  void dispose() {
    _drag.dispose();
    _cover.dispose();
    super.dispose();
  }

  _MainShellState get _shell => context.findAncestorStateOfType<_MainShellState>()!;

  void _onDown(PointerDownEvent event) {
    if (_cover.isCompleted) _drag.addPointer(event);
  }

  void _onUpdate(DragUpdateDetails details) => _cover.value -= details.primaryDelta! / context.size!.width;

  Future<void> _onEnd(DragEndDetails details) async {
    final velocity = details.primaryVelocity! / context.size!.width;
    final leaves = velocity.abs() >= _velocity ? velocity > 0 : _cover.value < .5;
    if (!leaves) return _return();
    await _cover.animateTo(0, duration: AppMotion.fast, curve: Curves.easeOut);
    if (mounted && widget.current == _community) _shell._leaveCommunity();
  }

  void _return() => _cover.animateTo(1, duration: AppMotion.normal, curve: AppMotion.enter);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _cover,
    builder: (context, _) {
      final behind = widget.current == _community && !_cover.isCompleted ? _shell._before : null;
      return Stack(
        fit: StackFit.expand,
        children: [
          for (var index = 0; index < places.length; index++)
            if (index != _community) _branch(index, isBehind: index == behind),
          if (behind != null) SwipeDim(_cover),
          // 뒤 갈래를 덮도록 늘 맨 위에 둔다
          _branch(_community),
          if (widget.current == _community && Theme.of(context).platform == TargetPlatform.iOS)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: _edge,
              child: Listener(behavior: HitTestBehavior.translucent, onPointerDown: _onDown),
            ),
        ],
      );
    },
  );

  Widget _branch(int index, {bool isBehind = false}) {
    final isCurrent = index == widget.current;
    final child = index == _community
        ? SwipeEdge(child: widget.children[index])
        : Scaffold(
            // 숨은 갈래의 머리줄은 그리지 않되, 보던 자리가 밀리지 않게 높이는 남긴다
            appBar: isCurrent || isBehind
                ? _Header(branch: index, isCurrent: isCurrent)
                : const PreferredSize(preferredSize: Size.fromHeight(kToolbarHeight), child: SizedBox()),
            body: widget.children[index],
          );
    return Offstage(
      key: ValueKey(index),
      offstage: !isCurrent && !isBehind,
      child: TickerMode(
        enabled: isCurrent,
        child: SlideTransition(
          position: index == _community
              ? _cover.drive(Tween(begin: const Offset(1, 0), end: Offset.zero))
              : (isBehind ? _cover : kAlwaysDismissedAnimation).drive(Tween(begin: Offset.zero, end: swipeBehindShift)),
          child: child,
        ),
      ),
    );
  }
}
