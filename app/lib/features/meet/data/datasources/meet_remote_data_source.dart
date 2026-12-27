import 'package:dio/dio.dart';

/// [path]는 /api/meets 뒤의 주소다.
class MeetRemoteDataSource {
  const MeetRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> get(String path) async =>
      (await _dio.get<Map<String, dynamic>>('/api/meets$path')).data!;

  /// 만들거나 들어간 방의 id를 준다.
  Future<String> postForId(String path, [Map<String, Object?>? body]) async =>
      (await _dio.post<Map<String, dynamic>>('/api/meets$path', data: body)).data!['id'] as String;

  Future<void> post(String path, Map<String, Object?> body) => _dio.post<void>('/api/meets$path', data: body);

  Future<void> put(String path, Map<String, Object?> body) => _dio.put<void>('/api/meets$path', data: body);

  Future<void> delete(String path) => _dio.delete<void>('/api/meets$path');
}
