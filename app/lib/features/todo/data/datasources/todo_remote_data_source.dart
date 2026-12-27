import 'package:dio/dio.dart';

/// [path]는 /api/todos 뒤의 주소다.
class TodoRemoteDataSource {
  const TodoRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> get(String path) async =>
      (await _dio.get<Map<String, dynamic>>('/api/todos$path')).data!;

  Future<List<dynamic>> getRows(String path) async => (await _dio.get<List<dynamic>>('/api/todos$path')).data!;

  Future<void> post(String path, Map<String, Object?> body) => _dio.post<void>('/api/todos$path', data: body);

  Future<void> put(String path, [Map<String, Object?>? body]) => _dio.put<void>('/api/todos$path', data: body);

  Future<void> delete(String path) => _dio.delete<void>('/api/todos$path');
}
