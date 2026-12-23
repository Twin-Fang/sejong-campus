import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/dio_provider.dart';
import '../network/session_store.dart';

final pushDeviceProvider = Provider<PushDevice>(
  (ref) => PushDevice(ref.watch(dioProvider), ref.watch(sessionStoreProvider)),
);

/// 이 기기를 로그인한 학생의 알림 받을 기기로 서버에 등록한다. 토큰은 로그에 남기지 않는다.
class PushDevice {
  PushDevice(this._dio, this._session);

  final Dio _dio;
  final SessionStore _session;

  String? _token;

  /// 로그아웃할 때 서버에서 지울 토큰. 아직 받지 못했으면 null이다.
  String? get token => _token;

  /// Firebase 시작 > 알림 권한 요청 > 기기 등록. 실패해도 앱은 그대로 쓴다.
  Future<void> start() async {
    try {
      await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;
      messaging.onTokenRefresh.listen(_useToken, onError: _logFailure);
      _session.addListener(_register);
      await messaging.requestPermission();
      // iOS는 따로 켜야 앱을 보고 있을 때도 알림이 뜬다
      await messaging.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
      final token = await messaging.getToken();
      if (token != null) _useToken(token);
    } catch (error) {
      // iOS가 APNs 토큰을 늦게 주면 여기로 오고, 그 뒤 onTokenRefresh가 등록한다
      _logFailure(error);
    }
  }

  void _useToken(String token) {
    _token = token;
    unawaited(_register());
  }

  // 같은 기기를 다시 등록하면 서버가 주인만 바꾼다
  Future<void> _register() async {
    final token = _token;
    if (token == null || !_session.isLoggedIn) return;
    try {
      await _dio.put<void>(
        '/api/me/notifications/device',
        data: {'token': token, 'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID'},
      );
    } catch (error) {
      _logFailure(error);
    }
  }

  void _logFailure(Object error) => debugPrint('알림 기기를 등록하지 못함: ${error.runtimeType}');
}
