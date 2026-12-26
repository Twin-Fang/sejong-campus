import 'package:dio/dio.dart';

class GatherRemoteDataSource {
  const GatherRemoteDataSource(this._dio);

  static const _path = '/api/gatherings';

  final Dio _dio;

  Future<Map<String, dynamic>> get(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>('$_path$path', queryParameters: query)).data!;

  Future<List<dynamic>> getList(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<List<dynamic>>('$_path$path', queryParameters: query)).data!;

  Future<Map<String, dynamic>> post(String path, [Map<String, Object?>? body]) async =>
      (await _dio.post<Map<String, dynamic>>('$_path$path', data: body)).data!;

  Future<void> put(String path, [Map<String, Object?>? body]) => _dio.put<void>('$_path$path', data: body);

  Future<void> delete(String path) => _dio.delete<void>('$_path$path');
}
