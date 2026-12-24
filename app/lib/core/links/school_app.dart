import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'open_link.dart';

const _channel = MethodChannel('sejongcampus/school_app');

/// 전자출결을 하는 "세종대학교 통합 모바일 앱"을 연다. 앱이 없거나 열 방법을 모르면 false다.
/// 아이폰은 주소로만 다른 앱을 열 수 있어 [iosUrl]이 필요하고, 안드로이드는 쓰지 않는다.
Future<bool> openSchoolApp(String? iosUrl) async {
  try {
    if (defaultTargetPlatform == TargetPlatform.android) return await _channel.invokeMethod<bool>('open') ?? false;
    return iosUrl != null && await launchUrl(Uri.parse(iosUrl), mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}

/// 세종대 앱의 설치 화면을 연다. 이미 설치했으면 그 화면에서 열 수 있다. 열지 못하면 false다.
Future<bool> openSchoolAppStore() => openOutsideApp(
  defaultTargetPlatform == TargetPlatform.android
      ? 'https://play.google.com/store/apps/details?id=kr.ac.sejong.smartcampus'
      : 'https://apps.apple.com/kr/app/id1465703023',
);
