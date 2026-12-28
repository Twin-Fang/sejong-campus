import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

// 뒤 화면이 어두워지는 정도와 앞 화면 경계의 그림자
const _dim = .12;
const _shadow = Color(0x1F000000);
const _shadowWidth = 20.0;

/// 뒤 화면이 왼쪽으로 물러나 있는 거리(폭의 비율).
const swipeBehindShift = Offset(-1 / 3, 0);

bool _isSwiping(NavigatorState navigator) =>
    navigator.userGestureInProgress && Theme.of(navigator.context).platform == TargetPlatform.iOS;

/// iOS의 기본 화면 전환. 기본값은 뒤 화면이 어두워지지 않고 그림자도 거의 없어, 흰 화면끼리 겹치면 앞뒤가 구분되지 않는다.
class SwipeBackTransitionsBuilder extends CupertinoPageTransitionsBuilder {
  const SwipeBackTransitionsBuilder();

  @override
  DelegatedTransitionBuilder get delegatedTransition => _slideBehind;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _slide(route, context, animation, secondaryAnimation, child, dim: animation);
}

/// 홈처럼 종류가 다른 뒤 화면의 움직임. 기본값은 미는 동안에도 빨라졌다 느려져 손가락과 어긋난다.
Widget? _slideBehind(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  bool allowSnapshotting,
  Widget? child,
) => _isSwiping(Navigator.of(context))
    ? SlideTransition(
        position: secondaryAnimation.drive(Tween(begin: Offset.zero, end: swipeBehindShift)),
        textDirection: Directionality.of(context),
        transformHitTests: false,
        child: child,
      )
    : CupertinoPageTransition.delegatedTransition(context, animation, secondaryAnimation, allowSnapshotting, child);

Widget _slide<T>(
  PageRoute<T> route,
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child, {
  required Animation<double> dim,
}) => Stack(
  fit: StackFit.passthrough,
  children: [
    SwipeDim(dim),
    CupertinoRouteTransitionMixin.buildPageTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      SwipeEdge(child: child),
    ),
  ],
);

/// 미는 동안 뒤 화면을 덮는 옅은 어둠. [animation]이 0이면 밝다.
class SwipeDim extends StatelessWidget {
  const SwipeDim(this.animation, {super.key});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: FadeTransition(
        opacity: animation.drive(Tween(begin: 0, end: _dim)),
        child: const ColoredBox(color: Colors.black),
      ),
    ),
  );
}

/// 앞 화면의 왼쪽 바깥에 그림자를 붙인다.
class SwipeEdge extends StatelessWidget {
  const SwipeEdge({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    clipBehavior: Clip.none,
    children: [
      const Positioned(
        left: -_shadowWidth,
        width: _shadowWidth,
        top: 0,
        bottom: 0,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0x00000000), _shadow])),
          ),
        ),
      ),
      // 화면보다 크게 그린 그림(로그인의 지도)이 뒤 화면 위로 비치지 않게 자른다
      ClipRect(child: child),
    ],
  );
}

/// 여닫는 움직임을 화면이 스스로 그리면서([ownMotionOf]), iOS에서 밀 때는 다른 화면처럼 옆으로 밀려나는 화면.
class SwipeBackPage extends Page<void> {
  const SwipeBackPage({
    super.key,
    required this.duration,
    required this.reverseDuration,
    this.behind,
    required this.child,
  });

  final Duration duration;
  final Duration reverseDuration;

  /// 여닫는 동안 뒤 화면의 움직임. 미는 동안에는 쓰지 않는 값(0)을 받는다.
  final Widget Function(Animation<double> animation, Widget? child)? behind;
  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _SwipeBackRoute(this);
}

class _SwipeBackRoute extends PageRoute<void> {
  _SwipeBackRoute(SwipeBackPage page) : super(settings: page);

  SwipeBackPage get _page => settings as SwipeBackPage;

  @override
  Duration get transitionDuration => _page.duration;

  @override
  Duration get reverseTransitionDuration => _page.reverseDuration;

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  DelegatedTransitionBuilder get delegatedTransition =>
      (_, _, secondaryAnimation, _, child) =>
          _Behind(animation: secondaryAnimation, navigator: navigator!, behind: _page.behind, child: child);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      Semantics(scopesRoute: true, explicitChildNodes: true, child: _page.child);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (Theme.of(context).platform != TargetPlatform.iOS) return child;
    final isSwiping = popGestureInProgress;
    return _slide(
      this,
      context,
      isSwiping ? animation : kAlwaysCompleteAnimation,
      secondaryAnimation,
      child,
      dim: isSwiping ? animation : kAlwaysDismissedAnimation,
    );
  }
}

/// [SwipeBackPage]의 뒤 화면. 미는 동안 왼쪽에서 제자리로 따라온다.
class _Behind extends StatelessWidget {
  const _Behind({required this.animation, required this.navigator, required this.behind, required this.child});

  final Animation<double> animation;
  final NavigatorState navigator;
  final Widget Function(Animation<double> animation, Widget? child)? behind;
  final Widget? child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: navigator.userGestureInProgressNotifier,
    builder: (_, _) => SlideTransition(
      position: (_isSwiping(navigator) ? animation : kAlwaysDismissedAnimation).drive(
        Tween(begin: Offset.zero, end: swipeBehindShift),
      ),
      child: behind?.call(_OwnMotion(animation, navigator, whileSwiping: 0), child) ?? child,
    ),
  );
}

/// 화면이 스스로 그리는 여닫는 움직임의 진행. 미는 동안에는 다 열린 모습(1)으로 멈춰 있다.
Animation<double> ownMotionOf(BuildContext context) {
  final route = ModalRoute.of(context)!;
  return _OwnMotion(route.animation!, route.navigator!, whileSwiping: 1);
}

@immutable
class _OwnMotion extends Animation<double> with AnimationWithParentMixin<double> {
  const _OwnMotion(this.parent, this._navigator, {required this.whileSwiping});

  @override
  final Animation<double> parent;
  final NavigatorState _navigator;
  final double whileSwiping;

  @override
  double get value => _isSwiping(_navigator) ? whileSwiping : parent.value;

  @override
  AnimationStatus get status => !_isSwiping(_navigator)
      ? parent.status
      : whileSwiping == 1
      ? AnimationStatus.completed
      : AnimationStatus.dismissed;

  // 화면을 다시 그릴 때마다 새로 만들어도 같은 것으로 본다
  @override
  bool operator ==(Object other) => other is _OwnMotion && other.parent == parent && other.whileSwiping == whileSwiping;

  @override
  int get hashCode => Object.hash(parent, whileSwiping);
}
