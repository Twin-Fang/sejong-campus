import 'dart:typed_data';

import 'package:dio/dio.dart';

/// 주소는 모두 /api부터 적는다.
class ShopRemoteDataSource {
  const ShopRemoteDataSource(this._dio);

  // 사진 한 장이 1MB 안팎이라 느린 인터넷에서도 끝나게 기다린다
  static const _uploadTimeout = Duration(seconds: 60);

  final Dio _dio;

  Future<Map<String, dynamic>> get(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>(path, queryParameters: query)).data!;

  Future<List<dynamic>> getList(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<List<dynamic>>(path, queryParameters: query)).data!;

  Future<Map<String, dynamic>> post(String path, [Map<String, Object?>? body]) async =>
      (await _dio.post<Map<String, dynamic>>(path, data: body)).data!;

  /// 받을 것이 없는 POST.
  Future<void> send(String path, [Map<String, Object?>? body]) => _dio.post<void>(path, data: body);

  Future<void> put(String path, [Map<String, Object?>? body]) => _dio.put<void>(path, data: body);

  Future<void> delete(String path) => _dio.delete<void>(path);

  Future<Map<String, dynamic>> upload(String purpose, Uint8List bytes) async => (await _dio.post<Map<String, dynamic>>(
    '/api/files',
    data: FormData.fromMap({'purpose': purpose, 'file': MultipartFile.fromBytes(bytes, filename: 'photo.jpg')}),
    options: Options(sendTimeout: _uploadTimeout, receiveTimeout: _uploadTimeout),
  )).data!;
}
