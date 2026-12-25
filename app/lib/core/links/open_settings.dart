import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// 휴대폰 설정에서 이 앱의 화면을 연다. 카메라 권한처럼 앱이 다시 물을 수 없는 것을 켤 때 쓴다.
Future<void> openAppSettings() async {
  if (defaultTargetPlatform == TargetPlatform.android) {
    await const MethodChannel('sejongcampus/device').invokeMethod<void>('openSettings');
  } else {
    await launchUrl(Uri.parse('app-settings:'));
  }
}
