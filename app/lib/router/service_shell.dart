import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:go_router/go_router.dart';

import '../core/analytics/screen_analytics.dart';
import '../core/network/session_store.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_haptics.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_space.dart';
import '../core/widgets/app_tab_bar.dart';
import '../core/widgets/edge_swipe_back.dart';
import '../core/widgets/notice_toast.dart';
import '../core/widgets/tab_scroll.dart';
import '../features/chat/presentation/providers/chat_rooms_provider.dart';
import '../features/intro/presentation/widgets/guest_view.dart';
import 'app_menu.dart';
import 'member_page.dart';

/// 앱 안의 별개 앱처럼 전용 하단 메뉴를 갖는 서비스. 정의는 그 기능의 폴더에 둔다.
class Service {
  const Service({required this.name, required this.icon, required this.tabs});

  final String name;

  /// 들어올 때 이름 옆에 보이는 그림.
  final String icon;
  final List<ServiceTab> tabs;
}

class ServiceTab {
  const ServiceTab({
    required this.label,
    required this.icon,
    required this.path,
    required this.page,
    this.guest,
    this.isNew,
    this.hasOwnHeader = false,
  });

  final String label;
  final String icon;

  /// 이 주소로 열면 이 탭이 켜진 채 서비스가 열린다.
  final String path;
  final Widget page;

  /// 있으면 로그인해야 쓰는 탭이다.
  final GuestTab? guest;

  /// 새 소식이 있어 메뉴에 점을 찍을지. 서비스를 보는 동안 지켜본다.
  final ProviderListenable<bool>? isNew;

  /// 화면이 머리줄까지 그린다. 로그인 전의 예시에는 서비스의 머리줄이 그대로 있다.
  final bool hasOwnHeader;
}

/// 서비스의 탭마다 하나씩인 주소. 탭을 옮겨도 주소는 바뀌지 않아 ←를 누르면 들어오기 전 화면으로 간다.
List<RouteBase> serviceRoutes(SessionStore session, Service service) => [
  for (final (index, tab) in service.tabs.indexed)
    GoRoute(
      path: tab.path,
      pageBuilder: (_, state) => _ServicePage(
        key: state.pageKey,
        child: _ServiceShell(session: session, service: service, initialIndex: index),
      ),
    ),
];

/// 지금 연 서비스에서 주소가 [path]인 탭으로 옮긴다. 서비스의 탭 화면에서만 부른다.
void openServiceTab(BuildContext context, String path) =>
    context.findAncestorStateOfType<_ServiceShellState>()!._open(path);

/// 서비스의 머리줄, 탭 화면, 하단 메뉴. 드나들 때 머리줄과 내용만 오르내리고 하단 메뉴는 제자리에서 바뀐다.
/// 드나드는 동안 본체의 메뉴는 숨기고 여기 있는 메뉴 하나가 앞 메뉴에서 바뀌어, 두 메뉴가 겹쳐 보이지 않는다.
class _ServiceShell extends ConsumerStatefulWidget {
  const _ServiceShell({required this.session, required this.service, required this.initialIndex});

  final SessionStore session;
  final Service service;
  final int initialIndex;

  @override
  ConsumerState<_ServiceShell> createState() => _ServiceShellState();
}

class _ServiceShellState extends ConsumerState<_ServiceShell> {
  late int _index = widget.initialIndex;
  late final _analytics = ref.read(screenAnalyticsProvider);

  String get _entry => widget.service.tabs[widget.initialIndex].path;

  /// 한 번이라도 연 탭. 처음 열 때 받고, 그 뒤로는 보던 자리를 남긴다.
  late final _opened = {_index};

  // 탭마다 따로 두어야 상태 막대를 눌렀을 때 보고 있는 탭만 맨 위로 간다
  late final _scrolls = [for (final _ in widget.service.tabs) ScrollController()];

  late final _animation = ModalRoute.of(context)!.animation!;
  late final _move = CurvedAnimation(parent: _animation, curve: AppMotion.enter, reverseCurve: AppMotion.enter.flipped);
  late final _fade = CurvedAnimation(
    parent: _animation,
    curve: const Interval(0, .6, curve: AppMotion.enter),
    // 나올 때도 앞의 180ms에 사라진다
    reverseCurve: Interval(.4, 1, curve: AppMotion.enter.flipped),
  );

  /// 바로 뒤에 있는 본체의 메뉴. 뒤가 메뉴 없는 화면이면 null이다.
  AppMenu? _behind;

  /// 커뮤니티에서 들어왔는지. 나갈 때 돌아가는 곳을 알린다.
  bool _isFromCommunity = false;

  /// 이 서비스의 메뉴를 보일 때인지. 들어온 첫 순간과 나가는 동안은 뒤의 메뉴다.
  late bool _isIn;

  @override
  void initState() {
    super.initState();
    // dispose에서는 ref를 읽을 수 없어 먼저 읽어 둔다
    _analytics;
    final config = GoRouter.of(context).routerDelegate.currentConfiguration;
    if (config.matches.length < 2) {
      // 링크로 바로 열었으면 나갈 때 홈이 뒤에 놓인다
      _behind = menuOf(Uri.parse('/'), hasNewChat: false);
      _isIn = true;
    } else {
      final menu = menuOf(config.uri, hasNewChat: ref.read(hasUnreadChatProvider).value ?? false);
      _isFromCommunity = menu.hasBack;
      if (config.matches[config.matches.length - 2] is ShellRouteMatch) _behind = menu;
      _isIn = _behind == null;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _animation.addStatusListener(_onStatus);
      if (!_isIn) setState(() => _isIn = true);
      // 링크로 바로 열었으면 옮겨 온 것이 아니라 알리지 않는다
      if (context.canPop()) {
        showMoveNotice(context, name: widget.service.name, icon: widget.service.icon);
      }
    });
  }

  @override
  void dispose() {
    _analytics.leaveService(_entry);
    _animation.removeStatusListener(_onStatus);
    _move.dispose();
    _fade.dispose();
    for (final scroll in _scrolls) {
      scroll.dispose();
    }
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.reverse) setState(() => _isIn = false);
  }

  void _select(int index) {
    AppHaptics.select();
    setState(() {
      _index = index;
      _opened.add(index);
    });
    _analytics.showServiceTab(_entry, widget.service.tabs[index].path);
  }

  void _open(String path) => _select(widget.service.tabs.indexWhere((tab) => tab.path == path));

  // ←, 가장자리 밀기, 기기의 뒤로 가기가 모두 이 길로 나간다
  void _onPop(bool didPop) {
    if (!didPop) context.go('/');
    showMoveNotice(
      context,
      name: _isFromCommunity ? communityPlace.label : homeName,
      icon: _isFromCommunity ? communityPlace.icon : homeIcon,
      isReturn: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.service.tabs;
    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) => _onPop(didPop),
      child: EdgeSwipeBack(
        child: Scaffold(
          // 드나드는 동안 뒤 화면이 비친다. 바탕은 안쪽 Scaffold가 칠한다
          backgroundColor: Colors.transparent,
          extendBody: true,
          body: AnimatedBuilder(
            animation: _move,
            builder: (_, child) =>
                Transform.translate(offset: Offset(0, AppSpace.s40 * (1 - _move.value)), child: child),
            child: FadeTransition(
              opacity: _fade,
              child: PrimaryScrollController(
                controller: _scrolls[_index],
                child: ListenableBuilder(
                  listenable: widget.session,
                  builder: (context, body) => Scaffold(
                    appBar: tabs[_index].hasOwnHeader && widget.session.isLoggedIn ? null : _header(context),
                    body: body,
                  ),
                  child: IndexedStack(
                    index: _index,
                    children: [
                      for (final (index, tab) in tabs.indexed)
                        PrimaryScrollController(
                          controller: _scrolls[index],
                          child: _opened.contains(index)
                              ? tabPage(widget.session, tab.page, guest: tab.guest)
                              : const SizedBox(),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: _menu(),
        ),
      ),
    );
  }

  Widget _menu() {
    final behind = _isIn ? null : _behind;
    return Visibility.maintain(
      // 뒤에 메뉴가 없으면 나갈 때 바로 치운다
      visible: _isIn || behind != null,
      child: behind == null
          ? AppTabBar(
              tabs: [
                for (final tab in widget.service.tabs)
                  (
                    label: tab.label,
                    icon: tab.icon,
                    path: tab.path,
                    hasBadge: tab.isNew != null && ref.watch(tab.isNew!),
                  ),
              ],
              currentIndex: _index,
              onTap: (index) {
                if (index == _index) scrollToTop(context, _scrolls[index]);
                _select(index);
              },
              onBack: () => Navigator.maybePop(context),
            )
          : AppTabBar(
              tabs: behind.tabs,
              currentIndex: behind.index,
              onTap: (_) {},
              onBack: behind.hasBack ? () {} : null,
            ),
    );
  }

  AppBar _header(BuildContext context) => AppBar(
    automaticallyImplyLeading: false,
    titleSpacing: AppSpace.s20,
    title: Semantics(header: true, child: Text(widget.service.name, style: Theme.of(context).textTheme.headlineSmall)),
  );
}

/// 뒤 화면을 물러나게 하며 열리는 화면. CustomTransitionPage로는 뒤 화면을 움직일 수 없어 따로 둔다.
class _ServicePage extends Page<void> {
  const _ServicePage({super.key, required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _ServiceRoute(this);
}

class _ServiceRoute extends PageRoute<void> {
  _ServiceRoute(_ServicePage page) : super(settings: page);

  @override
  Duration get transitionDuration => AppMotion.of(navigator!.context, AppMotion.normal);

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  DelegatedTransitionBuilder get delegatedTransition =>
      (_, _, secondaryAnimation, _, child) => _Receding(animation: secondaryAnimation, child: child);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      Semantics(scopesRoute: true, explicitChildNodes: true, child: (settings as _ServicePage).child);
}

/// 서비스가 덮고 있는 동안 숨는 본체의 하단 메뉴. 서비스의 메뉴가 그 자리에서 대신 바뀐다.
class UncoveredMenu extends StatelessWidget {
  const UncoveredMenu({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Visibility.maintain(visible: !(_Covered.maybeOf(context)?.isCovered ?? false), child: child);
}

class _Covered extends InheritedWidget {
  const _Covered({required this.isCovered, required super.child});

  final bool isCovered;

  static _Covered? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_Covered>();

  @override
  bool updateShouldNotify(_Covered oldWidget) => oldWidget.isCovered != isCovered;
}

/// 서비스 뒤에 남는 화면. 조금 작아지고, 드러난 가장자리는 바탕색으로 메운다.
class _Receding extends StatefulWidget {
  const _Receding({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget? child;

  @override
  State<_Receding> createState() => _RecedingState();
}

class _RecedingState extends State<_Receding> {
  late final _curve = CurvedAnimation(
    parent: widget.animation,
    curve: AppMotion.enter,
    reverseCurve: AppMotion.enter.flipped,
  );
  late final _scale = _curve.drive(Tween(begin: 1.0, end: AppMotion.recede));

  // Navigator는 새 화면을 첫 장면에 그리지 않는다. 그때 숨기면 메뉴가 비므로 움직이기 시작한 뒤에 넘긴다
  late bool _isCovered = widget.animation.value > 0;

  @override
  void initState() {
    super.initState();
    widget.animation.addListener(_onMove);
  }

  void _onMove() {
    final isCovered = widget.animation.value > 0;
    if (isCovered != _isCovered) setState(() => _isCovered = isCovered);
  }

  @override
  void dispose() {
    widget.animation.removeListener(_onMove);
    _curve.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.bgDefault,
    child: _Covered(
      isCovered: _isCovered,
      child: ScaleTransition(scale: _scale, alignment: Alignment.bottomCenter, child: widget.child),
    ),
  );
}
