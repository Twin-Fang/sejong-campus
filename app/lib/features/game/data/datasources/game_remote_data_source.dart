import 'package:dio/dio.dart';

/// [path]는 /api/games 뒤의 주소다.
class GameRemoteDataSource {
  const GameRemoteDataSource(this._dio);

  static const _root = '/api/games';

  final Dio _dio;

  Future<Map<String, dynamic>> get(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>('$_root$path', queryParameters: query)).data!;

  Future<List<Map<String, dynamic>>> getList(String path) async =>
      (await _dio.get<List<dynamic>>('$_root$path')).data!.cast<Map<String, dynamic>>();

  /// 답이 있는 요청.
  Future<Map<String, dynamic>> post(String path, Map<String, Object?> body) async =>
      (await _dio.post<Map<String, dynamic>>('$_root$path', data: body)).data!;

  /// 답이 없는 요청. [method]는 POST, PUT, DELETE다.
  Future<void> send(String method, String path, [Map<String, Object?>? body]) => _dio.request<void>(
    '$_root$path',
    data: body,
    options: Options(method: method),
  );
}
