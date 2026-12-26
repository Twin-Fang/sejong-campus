import 'package:dio/dio.dart';

const _root = '/api/official-accounts';

class OfficialRemoteDataSource {
  const OfficialRemoteDataSource(this._dio);

  final Dio _dio;

  /// [path]는 공식 계정의 주소 뒤에 붙는 것이다.
  Future<List<dynamic>> getList(String path) async => (await _dio.get<List<dynamic>>('$_root$path')).data!;

  Future<Map<String, dynamic>> getOne(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>('$_root$path', queryParameters: query)).data!;

  Future<void> post(String path, Map<String, Object?> body) => _dio.post<void>('$_root$path', data: body);

  Future<void> put(String path, [Map<String, Object?>? body]) => _dio.put<void>('$_root$path', data: body);

  Future<void> delete(String path) => _dio.delete<void>('$_root$path');
}
