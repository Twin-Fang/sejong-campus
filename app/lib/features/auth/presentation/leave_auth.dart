import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_haptics.dart';

/// 로그인이나 첫 설정을 마치면 가려던 화면으로, 없으면 보던 화면으로 돌아가 하려던 일([onLoggedIn])을 잇는다.
void leaveAuth(BuildContext context, String? from, VoidCallback? onLoggedIn) {
  AppHaptics.success();
  if (from != null) {
    context.go(from);
  } else if (context.canPop()) {
    context.pop();
  } else {
    context.go('/');
  }
  onLoggedIn?.call();
}
