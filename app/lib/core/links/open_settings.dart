import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

const _channel = MethodChannel('sejongcampus/device');

/// 휴대폰 설정에서 이 앱의 화면을 연다. 카메라 권한처럼 앱이 다시 물을 수 없는 것을 켤 때 쓴다.
Future<void> openAppSettings() async {
  if (defaultTargetPlatform == TargetPlatform.android) {
    await _channel.invokeMethod<void>('openSettings');
  } else {
    await launchUrl(Uri.parse('app-settings:'));
  }
}

/// 휴대폰 암호를 정하는 곳을 연다. 아이폰은 이 앱의 설정까지만 열 수 있다.
Future<void> openSecuritySettings() => defaultTargetPlatform == TargetPlatform.android
    ? _channel.invokeMethod<void>('openSecuritySettings')
    : openAppSettings();

/// 최근 앱 화면에 이 앱의 모습을 보일지 정한다. 아이폰은 앱이 뒤로 갈 때 화면을 직접 가린다.
Future<void> setRecentsVisible(bool visible) async {
  if (defaultTargetPlatform == TargetPlatform.android) await _channel.invokeMethod<void>('setRecentsVisible', visible);
}
