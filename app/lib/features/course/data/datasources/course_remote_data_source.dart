import 'package:dio/dio.dart';

class CourseRemoteDataSource {
  const CourseRemoteDataSource(this._dio);

  static const _path = '/api/ecampus';

  // 연결할 때와 글을 열 때는 서버가 학교에 다녀와서 답하므로 오래 걸린다
  static final _options = Options(receiveTimeout: const Duration(seconds: 30));

  final Dio _dio;

  /// [path]는 /api/ecampus 뒤의 주소다.
  Future<T> get<T>(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<T>('$_path$path', queryParameters: query, options: _options)).data!;

  Future<void> post(String path) => _dio.post<void>('$_path$path', options: _options);

  Future<void> put(String path, [Map<String, Object?>? query]) => _dio.put<void>('$_path$path', queryParameters: query);

  Future<Map<String, dynamic>> patch(String path, Map<String, Object?> body) async =>
      (await _dio.patch<Map<String, dynamic>>('$_path$path', data: body)).data!;

  Future<void> delete(String path) => _dio.delete<void>('$_path$path');
}
