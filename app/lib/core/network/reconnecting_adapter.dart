import 'dart:io' show HttpException, SocketException;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// 연결이 끊겨 실패한 조회 요청을 새 연결로 한 번 더 보낸다.
/// 앱을 내려 둔 동안 서버가 끊은 연결을, 다시 연 앱이 살아 있는 줄 알고 쓰기 때문이다.
class ReconnectingAdapter implements HttpClientAdapter {
  final _pooled = IOHttpClientAdapter();
  // 끊긴 연결이 여럿 남아 있을 수 있어, 다시 보낼 때는 남은 연결이 없는 쪽을 쓴다
  final _fresh = IOHttpClientAdapter();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    try {
      return await _pooled.fetch(options, requestStream, cancelFuture);
    } catch (error) {
      // 값을 바꾸는 요청은 서버가 이미 처리했을 수 있어 다시 보내지 않는다
      if (options.method != 'GET' || !_isDisconnected(error)) rethrow;
      options.persistentConnection = false;
      return _fresh.fetch(options, null, cancelFuture);
    }
  }

  @override
  void close({bool force = false}) {
    _pooled.close(force: force);
    _fresh.close(force: force);
  }

  bool _isDisconnected(Object error) =>
      error is SocketException ||
      error is HttpException ||
      (error is DioException && error.type == DioExceptionType.connectionError);
}
