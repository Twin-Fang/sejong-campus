import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'open_link.dart';

/// 휴대폰에서 누른 초대, 공유한 화면, 앱 전용 주소의 링크를 앱의 화면으로 연다. 여는 주소는 AndroidManifest.xml과 웹의 apple-app-site-association에도 있다.
/// 그대로 두면 go_router가 보던 화면을 모두 지우고 열어서, 먼저 받아 보던 화면 위에 쌓는다.
class InviteLinks with WidgetsBindingObserver {
  /// 앱이 켜지자마자 만들어야 한다. 물러난 채 꺼진 안드로이드 앱을 켠 링크는 화면이 뜨기 전에 온다.
  InviteLinks() {
    final binding = WidgetsBinding.instance..addObserver(this);
    // 꺼져 있던 안드로이드 앱을 켠 링크는 첫 주소로 온다
    _waiting = Uri.tryParse(binding.platformDispatcher.defaultRouteName);
  }

  GoRouter? _router;

  /// 화면이 뜨기 전에 받은 링크.
  Uri? _waiting;

  /// 첫 화면이 뜨면 기다리던 링크를 열고, 그 뒤로는 받는 대로 연다.
  void start(GoRouter router) => WidgetsBinding.instance.addPostFrameCallback((_) {
    _router = router;
    if (_waiting case final waiting?) _open(waiting);
  });

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) {
    _open(routeInformation.uri);
    return SynchronousFuture(true);
  }

  void _open(Uri uri) {
    final router = _router;
    if (router == null) {
      _waiting = uri;
      return;
    }
    // 다른 앱이 아무 화면이나 열지 못하게 초대와 공유하는 화면만 받는다
    final link = readLink(uri);
    if (link != null) openScreen(router, '$link');
  }
}
