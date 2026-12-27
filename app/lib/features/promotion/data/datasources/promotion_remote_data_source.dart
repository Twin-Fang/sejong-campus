import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';

/// [path]는 /api/promotions 뒤의 주소다.
class PromotionRemoteDataSource {
  const PromotionRemoteDataSource(this._dio);

  static const _root = '/api/promotions';

  final Dio _dio;

  Future<Map<String, dynamic>> get(String path) async => (await _dio.get<Map<String, dynamic>>('$_root$path')).data!;

  /// 답이 있는 요청.
  Future<Map<String, dynamic>> post(String path) async => (await _dio.post<Map<String, dynamic>>('$_root$path')).data!;

  /// 답을 쓰지 않는 요청. [method]는 POST, PUT, DELETE다.
  Future<void> send(String method, String path, [Map<String, Object?>? body]) => _dio.request<void>(
    '$_root$path',
    data: body,
    options: Options(method: method),
  );

  Future<Uint8List> download(String path) => getBytes(_dio, '$_root$path');
}
