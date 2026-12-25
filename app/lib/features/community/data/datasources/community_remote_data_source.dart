import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';

const _base = '/api/community';

class CommunityRemoteDataSource {
  const CommunityRemoteDataSource(this._dio);

  final Dio _dio;

  /// [path]는 /api/community 뒤의 주소다.
  Future<Map<String, dynamic>> getOne(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>('$_base$path', queryParameters: query)).data!;

  Future<List<dynamic>> getList(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<List<dynamic>>('$_base$path', queryParameters: query)).data!;

  Future<Map<String, dynamic>> post(String path, Map<String, Object?> body) async =>
      (await _dio.post<Map<String, dynamic>>('$_base$path', data: body)).data!;

  Future<Uint8List> getFile(String path) => getBytes(_dio, '$_base$path');

  /// 내가 올린 파일. 아직 글에 붙이지 않은 것도 받는다.
  Future<Uint8List> getUploaded(String id) => getBytes(_dio, '/api/files/$id/content');

  Future<Map<String, dynamic>> upload(String name, Uint8List bytes) async => (await _dio.post<Map<String, dynamic>>(
    '/api/files',
    data: FormData.fromMap({'purpose': 'COMMUNITY_ATTACHMENT', 'file': MultipartFile.fromBytes(bytes, filename: name)}),
  )).data!;

  Future<void> put(String path, [Map<String, Object?>? body]) => _dio.put<void>('$_base$path', data: body);

  Future<void> delete(String path) => _dio.delete<void>('$_base$path');
}
