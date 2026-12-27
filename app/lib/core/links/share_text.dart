import 'package:flutter/services.dart';

/// 휴대폰의 공유 창을 열어 글을 다른 앱으로 보낸다.
Future<void> shareText(String text) => const MethodChannel('sejongcampus/share').invokeMethod<void>('text', text);
