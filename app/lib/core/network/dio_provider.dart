import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'reconnecting_adapter.dart';
import 'session_interceptor.dart';
import 'session_store.dart';

// 로컬 서버를 볼 때는 --dart-define=API_BASE_URL=http://localhost:8080
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://api.sejong-campus.chuseok22.com');
const _timeout = Duration(seconds: 10);

/// main에서 저장된 값을 읽어 넣는다.
final sessionStoreProvider = Provider<SessionStore>((ref) => throw UnimplementedError('main에서 덮어쓴다'));

/// 로그인 쿠키의 값. 로그인하지 않았으면 null이다.
/// 학생 자료를 담는 provider는 이것을 watch해서, 로그인이 바뀌면 다시 받는다. 다시 받는 동안 앞 학생의 값이 남아 있으므로
/// 화면은 isReloading일 때 그 값을 보이지 않는다.
final sessionTokenProvider = Provider.autoDispose<String?>((ref) {
  final session = ref.watch(sessionStoreProvider);
  session.addListener(ref.invalidateSelf);
  ref.onDispose(() => session.removeListener(ref.invalidateSelf));
  return session.token;
});

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: _timeout,
      receiveTimeout: _timeout,
      // 쿠키가 다른 서버로 따라가지 않게 옮겨 가라는 응답은 따르지 않는다
      followRedirects: false,
    ),
  );
  dio.httpClientAdapter = ReconnectingAdapter();
  dio.interceptors.add(SessionInterceptor(ref.watch(sessionStoreProvider), Uri.parse(apiBaseUrl)));
  if (kDebugMode) dio.interceptors.add(_requestLog);
  ref.onDispose(dio.close);
  return dio;
});

// 비밀번호, 쿠키, 응답에 든 개인 값이 남지 않게 방식, 경로, 상태만 적는다
final _requestLog = InterceptorsWrapper(
  onResponse: (response, handler) {
    final request = response.requestOptions;
    debugPrint('${request.method} ${request.uri.path} ${response.statusCode}');
    handler.next(response);
  },
  onError: (error, handler) {
    final request = error.requestOptions;
    debugPrint('${request.method} ${request.uri.path} ${error.response?.statusCode ?? error.type.name}');
    handler.next(error);
  },
);
