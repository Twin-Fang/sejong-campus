import 'dart:io';

import 'package:flutter/services.dart';

const _channel = MethodChannel('sejongcampus/device');

/// 기기 종류와 운영체제 버전. 예: iPhone (iOS 26.2), Pixel 9 (Android 16)
Future<String> readDeviceName() async {
  if (Platform.isAndroid) return await _channel.invokeMethod<String>('name') ?? 'Android';
  // "Version 26.2 (Build 23C52)" 꼴이다
  final version = RegExp(r'\d+(\.\d+)*').stringMatch(Platform.operatingSystemVersion);
  return version == null ? 'iPhone' : 'iPhone (iOS $version)';
}
