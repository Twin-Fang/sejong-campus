import 'package:flutter/services.dart';

const _channel = MethodChannel('sejongcampus/document');

/// 휴대폰의 인쇄 창을 연다. [name]은 확장자까지 적은 파일 이름이다.
Future<void> printPdf(String name, Uint8List pdf) => _channel.invokeMethod<void>('print', {'name': name, 'pdf': pdf});

/// 휴대폰의 공유 창을 열어 PDF를 저장하거나 다른 앱으로 보낸다.
Future<void> sharePdf(String name, Uint8List pdf) => _channel.invokeMethod<void>('share', {'name': name, 'pdf': pdf});
