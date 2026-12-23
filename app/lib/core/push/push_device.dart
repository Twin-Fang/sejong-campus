import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/dio_provider.dart';
import '../network/session_store.dart';

/// 기기 설정에서 알림을 막아 두었는지. Firebase를 시작하지 못했으면 알 수 없어 false다.
final pushBlockedProvider = FutureProvider.autoDispose<bool>((ref) async {
  if (Firebase.apps.isEmpty) return false;
  final settings = await FirebaseMessaging.instance.getNotificationSettings();
  return settings.authorizationStatus == AuthorizationStatus.denied;
});

final pushDeviceProvider = Provider<PushDevice>(
  (ref) => PushDevice(ref.watch(dioProvider), ref.watch(sessionStoreProvider)),
);

/// 이 기기를 로그인한 학생의 알림 받을 기기로 서버에 등록한다. 토큰은 로그에 남기지 않는다.
class PushDevice {
  PushDevice(this._dio, this._session);

  final Dio _dio;
  final SessionStore _session;

  String? _token;
  Future<void> _lastSync = Future.value();

  /// 로그아웃할 때 서버에서 지울 토큰. 아직 받지 못했으면 null이다.
  String? get token => _token;

  /// Firebase 시작 > 기기 등록 > 알림 권한 요청. 실패해도 앱은 그대로 쓴다.
  /// 푸시를 누르면 [onOpen]에 서버가 함께 보낸 값을 준다.
  Future<void> start({required void Function(Map<String, dynamic> data) onOpen}) async {
    try {
      await Firebase.initializeApp();
      final messaging = FirebaseMessaging.instance;
      // iOS가 APNs 토큰을 늦게 주면 getToken이 실패하고, 그 뒤 여기로 온다
      messaging.onTokenRefresh.listen((token) {
        if (_session.isLoggedIn) _sync(token);
      }, onError: _logFailure);
      _session.addListener(_sync);
      _sync();
      FirebaseMessaging.onMessageOpenedApp.listen((message) => onOpen(message.data));
      // 꺼져 있던 앱을 푸시로 켰을 때
      final opened = await messaging.getInitialMessage();
      if (opened != null) onOpen(opened.data);
      await messaging.requestPermission();
      // iOS는 따로 켜야 앱을 보고 있을 때도 알림이 뜬다
      await messaging.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
    } catch (error) {
      _logFailure(error);
    }
  }

  // 등록과 해제가 뒤바뀌지 않게 앞의 일이 끝난 뒤에 한다
  void _sync([String? newToken]) {
    _lastSync = _lastSync.then((_) async {
      try {
        await (_session.isLoggedIn ? _register(newToken) : _unregister());
      } catch (error) {
        _logFailure(error);
      }
    });
  }

  // 같은 기기를 다시 등록하면 서버가 주인만 바꾼다
  Future<void> _register(String? newToken) async {
    final token = _token = newToken ?? await FirebaseMessaging.instance.getToken();
    if (token == null) return;
    await _dio.put<void>(
      '/api/me/notifications/device',
      data: {'token': token, 'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID'},
    );
  }

  // 서버에 닿지 못한 로그아웃이나 로그인 만료 뒤에도 앞 학생의 알림이 오지 않게 토큰을 버린다
  Future<void> _unregister() async {
    _token = null;
    await FirebaseMessaging.instance.deleteToken();
  }

  void _logFailure(Object error) => debugPrint('알림 기기를 맞추지 못함: ${error.runtimeType}');
}
