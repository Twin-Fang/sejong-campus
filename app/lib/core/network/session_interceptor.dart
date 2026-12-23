import 'dart:io' show Cookie;

import 'package:dio/dio.dart';

import 'session_store.dart';

/// 우리 API 서버에만 로그인 쿠키를 싣고, 서버가 쿠키를 바꾸면 저장한다.
class SessionInterceptor extends Interceptor {
  SessionInterceptor(this._session, Uri baseUrl) : _origin = baseUrl.origin;

  final SessionStore _session;
  final String _origin;

  String get _cookie => '${SessionStore.cookieName}=${_session.token}';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_session.isLoggedIn && options.uri.origin == _origin) options.headers['cookie'] = _cookie;
    handler.next(options);
  }

  @override
  Future<void> onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) async {
    if (response.requestOptions.uri.origin == _origin) {
      for (final header in response.headers['set-cookie'] ?? const <String>[]) {
        // 앞단이 준 다른 쿠키는 모양이 틀릴 수 있어 읽지 않는다
        if (!header.startsWith('${SessionStore.cookieName}=')) continue;
        final value = Cookie.fromSetCookieValue(header).value;
        await _session.save(value.isEmpty ? null : value);
      }
    }
    handler.next(response);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    if (_isExpired(err)) await _session.save(null);
    handler.next(err);
  }

  bool _isExpired(DioException error) {
    if (error.response?.statusCode != 401) return false;
    final request = error.requestOptions;
    // 로그인 요청과, 비밀번호를 다시 적는 요청(성적 받기)의 401은 로그인이 풀린 것이 아니다
    if (request.uri.path.startsWith('/api/auth/')) return false;
    final body = error.response?.data;
    if (body is Map && body['reason'] == 'WRONG_CREDENTIALS') return false;
    // 그 사이에 새로 로그인했으면 지난 요청의 401로 지우지 않는다
    return _session.isLoggedIn && request.headers['cookie'] == _cookie;
  }
}
