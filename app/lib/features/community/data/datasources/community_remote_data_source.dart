import 'package:dio/dio.dart';

const _base = '/api/community';

class CommunityRemoteDataSource {
  const CommunityRemoteDataSource(this._dio);

  final Dio _dio;

  /// [path]는 /api/community 뒤의 주소다.
  Future<Map<String, dynamic>> getOne(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>('$_base$path', queryParameters: query)).data!;

  Future<List<dynamic>> getList(String path) async => (await _dio.get<List<dynamic>>('$_base$path')).data!;

  Future<Map<String, dynamic>> post(String path, Map<String, Object?> body) async =>
      (await _dio.post<Map<String, dynamic>>('$_base$path', data: body)).data!;

  Future<void> put(String path, [Map<String, Object?>? body]) => _dio.put<void>('$_base$path', data: body);

  Future<void> delete(String path) => _dio.delete<void>('$_base$path');
}
