import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session_interceptor.dart';
import 'session_store.dart';

// 로컬 서버를 볼 때는 --dart-define=API_BASE_URL=http://localhost:8080
const _baseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://api.sejong-campus.chuseok22.com');
const _timeout = Duration(seconds: 10);

/// main에서 저장된 값을 읽어 넣는다.
final sessionStoreProvider = Provider<SessionStore>((ref) => throw UnimplementedError('main에서 덮어쓴다'));

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: _timeout,
      receiveTimeout: _timeout,
      // 쿠키가 다른 서버로 따라가지 않게 옮겨 가라는 응답은 따르지 않는다
      followRedirects: false,
    ),
  );
  dio.interceptors.add(SessionInterceptor(ref.watch(sessionStoreProvider), Uri.parse(_baseUrl)));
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
