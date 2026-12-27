import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';

/// [path]는 /api/events 뒤의 주소다.
class EventRemoteDataSource {
  const EventRemoteDataSource(this._dio);

  static const _root = '/api/events';

  final Dio _dio;

  Future<Map<String, dynamic>> get(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>('$_root$path', queryParameters: query)).data!;

  /// 답이 있는 요청.
  Future<Map<String, dynamic>> post(String path, [Map<String, Object?>? body]) async =>
      (await _dio.post<Map<String, dynamic>>('$_root$path', data: body)).data!;

  /// 답이 없는 요청. [method]는 POST, PUT, DELETE다.
  Future<void> send(String method, String path, [Map<String, Object?>? body]) => _dio.request<void>(
    '$_root$path',
    data: body,
    options: Options(method: method),
  );

  Future<Uint8List> download(String path) => getBytes(_dio, '$_root$path');
}
