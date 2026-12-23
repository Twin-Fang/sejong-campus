import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// 탭 화면은 계속 살아 있어 한 번 받은 것이 남는다. [path] 화면이 다시 맨 위에 오거나(탭으로 돌아옴, 위에 띄운 화면을
/// 닫음) 그 화면에서 앱이 다시 앞으로 오면 [onReturn]을 부른다. 다른 탭으로 옮겨 가면 [onLeave]를 부른다.
class RefetchOnReturn extends StatefulWidget {
  const RefetchOnReturn({super.key, required this.path, required this.onReturn, this.onLeave, required this.child});

  final String path;
  final VoidCallback onReturn;
  final VoidCallback? onLeave;
  final Widget child;

  @override
  State<RefetchOnReturn> createState() => _RefetchOnReturnState();
}

class _RefetchOnReturnState extends State<RefetchOnReturn> {
  late final GoRouter _router;
  late final AppLifecycleListener _lifecycle;
  late bool _onPath;
  late bool _onTop;

  // uri는 탭의 주소라 위에 공지나 로그인을 띄워도 그대로고, 맨 위 화면은 matches의 끝에 있다
  bool get _isOnPath => _router.routerDelegate.currentConfiguration.uri.path == widget.path;
  bool get _isOnTop => _router.routerDelegate.currentConfiguration.lastOrNull?.matchedLocation == widget.path;

  @override
  void initState() {
    super.initState();
    _router = GoRouter.of(context);
    _onPath = _isOnPath;
    _onTop = _isOnTop;
    _router.routerDelegate.addListener(_onRoute);
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_isOnTop) widget.onReturn();
      },
    );
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_onRoute);
    _lifecycle.dispose();
    super.dispose();
  }

  void _onRoute() {
    final onPath = _isOnPath, onTop = _isOnTop;
    if (_onPath && !onPath) widget.onLeave?.call();
    if (!_onTop && onTop) widget.onReturn();
    _onPath = onPath;
    _onTop = onTop;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
