import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';

const _root = '/api/student-news';

class StudentNewsRemoteDataSource {
  const StudentNewsRemoteDataSource(this._dio);

  // 그림 한 장이 1MB 안팎이라 느린 인터넷에서도 끝나게 기다린다
  static const _uploadTimeout = Duration(seconds: 60);

  final Dio _dio;

  /// [path]는 학생 소식의 주소 뒤에 붙는 것이다.
  Future<List<dynamic>> getList([String path = '']) async => (await _dio.get<List<dynamic>>('$_root$path')).data!;

  Future<Map<String, dynamic>> getOne(String path) async => (await _dio.get<Map<String, dynamic>>('$_root$path')).data!;

  Future<Map<String, dynamic>> create(Map<String, Object?> body) async =>
      (await _dio.post<Map<String, dynamic>>(_root, data: body)).data!;

  Future<void> put(String path, [Map<String, Object?>? body]) => _dio.put<void>('$_root$path', data: body);

  Future<void> delete(String path) => _dio.delete<void>('$_root$path');

  /// [path]는 전체 주소다.
  Future<Uint8List> getPoster(String path) => getBytes(_dio, path);

  Future<Map<String, dynamic>> upload(Uint8List bytes) async => (await _dio.post<Map<String, dynamic>>(
    '/api/files',
    data: FormData.fromMap({
      'purpose': 'STUDENT_NEWS_POSTER',
      'file': MultipartFile.fromBytes(bytes, filename: 'poster.jpg'),
    }),
    options: Options(sendTimeout: _uploadTimeout, receiveTimeout: _uploadTimeout),
  )).data!;
}
