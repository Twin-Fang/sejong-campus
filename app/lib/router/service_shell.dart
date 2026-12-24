import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:go_router/go_router.dart';

import '../core/network/session_store.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_haptics.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_space.dart';
import '../core/widgets/app_tab_bar.dart';
import '../core/widgets/edge_swipe_back.dart';
import '../core/widgets/line_icon.dart';
import '../core/widgets/notice_toast.dart';
import '../features/intro/presentation/widgets/guest_view.dart';
import 'member_page.dart';

const _closePath = 'M7 7l10 10M17 7L7 17';

// 본체 메뉴의 질문 단추(62)와 그 사이(8). 드나들 때 메뉴가 이만큼 넓어지고 좁아진다
const _searchWidth = 70.0;

/// 앱 안의 별개 앱처럼 전용 하단 메뉴를 갖는 서비스. 정의는 그 기능의 폴더에 둔다.
class Service {
  const Service({required this.name, required this.tabs});

  final String name;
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
}

/// 서비스의 탭마다 하나씩인 주소. 탭을 옮겨도 주소는 바뀌지 않아 ✕를 누르면 들어오기 전 화면으로 간다.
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

  /// 한 번이라도 연 탭. 처음 열 때 받고, 그 뒤로는 보던 자리를 남긴다.
  late final _opened = {_index};

  // 탭마다 따로 두어야 상태 막대를 눌렀을 때 보고 있는 탭만 맨 위로 간다
  late final _scrolls = [for (final _ in widget.service.tabs) ScrollController()];

  late final _animation = ModalRoute.of(context)!.animation!;
  late final _move = CurvedAnimation(parent: _animation, curve: AppMotion.enter, reverseCurve: AppMotion.enter.flipped);
  // 나올 때도 앞의 180ms에 사라져야 하단 메뉴가 본체 화면 위에 남지 않는다
  static final _leaving = Interval(.4, 1, curve: AppMotion.enter.flipped);
  late final _fade = CurvedAnimation(
    parent: _animation,
    curve: const Interval(0, .6, curve: AppMotion.enter),
    reverseCurve: _leaving,
  );
  // 흐려지는 동안에는 유리가 뒤를 비추지 못해, 들어올 때는 메뉴를 처음부터 다 보인다
  late final _menuFade = CurvedAnimation(parent: _animation, curve: const Threshold(0), reverseCurve: _leaving);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // 링크로 바로 열었으면 옮겨 온 것이 아니라 알리지 않는다
      if (mounted && context.canPop()) {
        showNotice(context, '${_withDirection(widget.service.name)} 이동했어요', betweenServices: true);
      }
    });
  }

  @override
  void dispose() {
    _move.dispose();
    _fade.dispose();
    _menuFade.dispose();
    for (final scroll in _scrolls) {
      scroll.dispose();
    }
    super.dispose();
  }

  void _select(int index) {
    AppHaptics.select();
    setState(() {
      _index = index;
      _opened.add(index);
    });
  }

  void _open(String path) => _select(widget.service.tabs.indexWhere((tab) => tab.path == path));

  // ✕, 가장자리 밀기, 기기의 뒤로 가기가 모두 이 길로 나간다
  void _onPop(bool didPop) {
    if (!didPop) context.go('/');
    showNotice(context, '세종캠퍼스로 돌아왔어요', betweenServices: true);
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
                child: Scaffold(
                  appBar: _header(context),
                  body: IndexedStack(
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
          bottomNavigationBar: AnimatedBuilder(
            animation: _move,
            builder: (_, child) => Padding(
              padding: EdgeInsets.only(right: _searchWidth * (1 - _move.value)),
              child: child,
            ),
            child: FadeTransition(
              opacity: _menuFade,
              child: AppTabBar(
                tabs: [
                  for (final tab in tabs)
                    (label: tab.label, icon: tab.icon, isNew: tab.isNew != null && ref.watch(tab.isNew!)),
                ],
                currentIndex: _index,
                onTap: _select,
              ),
            ),
          ),
        ),
      ),
    );
  }

  AppBar _header(BuildContext context) => AppBar(
    automaticallyImplyLeading: false,
    titleSpacing: AppSpace.s20,
    title: Semantics(header: true, child: Text(widget.service.name, style: Theme.of(context).textTheme.headlineSmall)),
    actions: [
      IconButton(tooltip: '닫기', onPressed: () => Navigator.maybePop(context), icon: const LineIcon(_closePath)),
    ],
  );
}

/// 받침이 있으면 '으로', 없거나 ㄹ이면 '로'를 붙인다.
String _withDirection(String name) {
  final last = (name.runes.last - 0xAC00) % 28;
  return '$name${last == 0 || last == 8 ? '로' : '으로'}';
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

  @override
  void dispose() {
    _curve.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.bgDefault,
    child: ScaleTransition(scale: _scale, alignment: Alignment.bottomCenter, child: widget.child),
  );
}
