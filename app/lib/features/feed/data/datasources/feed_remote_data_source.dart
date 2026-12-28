import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';

class FeedRemoteDataSource {
  const FeedRemoteDataSource(this._dio);

  // 사진 한 장이 1MB 안팎이라 느린 인터넷에서도 끝나게 기다린다
  static const _uploadTimeout = Duration(seconds: 60);

  final Dio _dio;

  /// [path]는 /api 뒤의 주소다.
  Future<Map<String, dynamic>> getOne(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>('/api$path', queryParameters: query)).data!;

  Future<List<dynamic>> getList(String path) async => (await _dio.get<List<dynamic>>('/api$path')).data!;

  Future<Map<String, dynamic>> post(String path, [Map<String, Object?>? body]) async =>
      (await _dio.post<Map<String, dynamic>>('/api$path', data: body)).data!;

  /// 돌려주는 것이 없는 요청이다.
  Future<void> send(String path, Map<String, Object?> body) => _dio.post<void>('/api$path', data: body);

  Future<Map<String, dynamic>> putOne(String path, Map<String, Object?> body) async =>
      (await _dio.put<Map<String, dynamic>>('/api$path', data: body)).data!;

  Future<Map<String, dynamic>> deleteOne(String path) async =>
      (await _dio.delete<Map<String, dynamic>>('/api$path')).data!;

  Future<void> put(String path, [Map<String, Object?>? body]) => _dio.put<void>('/api$path', data: body);

  Future<void> delete(String path) => _dio.delete<void>('/api$path');

  /// [path]는 서버가 준 전체 주소다.
  Future<Uint8List> getPhoto(String path) => getBytes(_dio, path);

  Future<Map<String, dynamic>> upload(String purpose, Uint8List bytes) async => (await _dio.post<Map<String, dynamic>>(
    '/api/files',
    data: FormData.fromMap({'purpose': purpose, 'file': MultipartFile.fromBytes(bytes, filename: 'photo.jpg')}),
    options: Options(sendTimeout: _uploadTimeout, receiveTimeout: _uploadTimeout),
  )).data!;
}
