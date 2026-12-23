import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// 홈 화면의 앱 아이콘을 고른 캐릭터에 맞춘다
class AppIcon {
  AppIcon() {
    AppLifecycleListener(
      onStateChange: (state) {
        if (state == _applyState) _apply();
      },
    );
  }

  static const _channel = MethodChannel('sejongcampus/app_icon');

  // iOS는 앱이 켜져 있을 때만 바꿀 수 있고, Android는 켜져 있을 때 바꾸면 앱이 닫힐 수 있다
  static final _applyState = defaultTargetPlatform == TargetPlatform.iOS
      ? AppLifecycleState.resumed
      : AppLifecycleState.paused;

  String? _avatar;

  /// 캐릭터 값(`GATE`, `S` …). 아직 모르면 null, 로그아웃이면 `GATE`
  set avatar(String? value) {
    _avatar = value;
    if (WidgetsBinding.instance.lifecycleState == _applyState) _apply();
  }

  void _apply() {
    // Android 디버그에서 아이콘을 바꾸면 flutter run이 켠 화면이 닫힌다
    if (_avatar == null || (kDebugMode && defaultTargetPlatform == TargetPlatform.android)) return;
    unawaited(_channel.invokeMethod<void>('set', _avatar));
  }
}
