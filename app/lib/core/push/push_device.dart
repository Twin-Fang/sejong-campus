import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../firebase_app.dart';
import '../network/dio_provider.dart';
import '../network/session_store.dart';
import 'push_system.dart';

final pushDeviceProvider = Provider<PushDevice>(
  (ref) => PushDevice(ref.watch(dioProvider), ref.watch(sessionStoreProvider), () => ref.read(firebaseAppProvider)),
);

/// 휴대폰이 이 앱의 알림을 허용했는지.
final pushAllowedProvider = FutureProvider.autoDispose<bool>((ref) => ref.watch(pushDeviceProvider).isAllowed());

/// 이 기기를 로그인한 학생의 알림 받을 기기로 서버에 등록한다. 토큰은 로그에 남기지 않는다.
class PushDevice {
  PushDevice(this._dio, this._session, this._startFirebase);

  final Dio _dio;
  final SessionStore _session;
  final Future<void> Function() _startFirebase;

  String? _token;
  Future<void> _lastSync = Future.value();

  /// 로그아웃할 때 서버에서 지울 토큰. 아직 받지 못했으면 null이다.
  String? get token => _token;

  /// Firebase 시작 > 기기 등록. 실패해도 앱은 그대로 쓴다. 권한은 까닭을 알린 뒤 [askPermission]으로 묻는다.
  /// 푸시를 누르면 [onOpen]에 서버가 함께 보낸 값을, 앱을 보고 있을 때 받으면 [onReceive]에 제목과 그 값을 준다.
  Future<void> start({
    required void Function(Map<String, dynamic> data) onOpen,
    required void Function(String title, Map<String, dynamic> data) onReceive,
  }) async {
    try {
      await _startFirebase();
      final messaging = FirebaseMessaging.instance;
      // iOS가 APNs 토큰을 늦게 주면 getToken이 실패하고, 그 뒤 여기로 온다
      messaging.onTokenRefresh.listen((token) {
        if (_session.isLoggedIn) _sync(token);
      }, onError: _logFailure);
      _session.addListener(_sync);
      _sync();
      FirebaseMessaging.onMessage.listen((message) => onReceive(message.notification?.title ?? '', message.data));
      FirebaseMessaging.onMessageOpenedApp.listen((message) => onOpen(message.data));
      // 꺼져 있던 앱을 푸시로 켰을 때
      final opened = await messaging.getInitialMessage();
      if (opened != null) onOpen(opened.data);
      // iOS는 따로 켜야 앱을 보고 있을 때도 알림이 뜬다
      await messaging.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
    } catch (error) {
      _logFailure(error);
    }
  }

  /// 알림 권한을 묻고 허용했는지 돌려준다. 이미 답한 기기에서는 묻는 창 없이 앞의 답이 온다.
  Future<bool> askPermission() => _allowed(() => FirebaseMessaging.instance.requestPermission());

  Future<bool> isAllowed() => _allowed(() => FirebaseMessaging.instance.getNotificationSettings());

  Future<bool> _allowed(Future<NotificationSettings> Function() read) async {
    try {
      final status = (await read()).authorizationStatus;
      return status == AuthorizationStatus.authorized || status == AuthorizationStatus.provisional;
    } catch (error) {
      _logFailure(error);
      return false;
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
    await _makeChannels();
  }

  // 도메인은 서버가 정하므로 이름을 받아서 만든다
  Future<void> _makeChannels() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final settings = await _dio.get<Map<String, dynamic>>('/api/me/notifications/settings');
    await setPushChannels({
      for (final domain in (settings.data!['domains'] as List).cast<Map<String, dynamic>>())
        domain['code'] as String: domain['label'] as String,
    });
  }

  // 서버에 닿지 못한 로그아웃이나 로그인 만료 뒤에도 앞 학생의 알림이 오지 않게 토큰을 버린다
  Future<void> _unregister() async {
    _token = null;
    await FirebaseMessaging.instance.deleteToken();
  }

  void _logFailure(Object error) => debugPrint('알림 기기를 맞추지 못함: ${error.runtimeType}');
}
