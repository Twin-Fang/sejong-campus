import 'package:dio/dio.dart';

const _base = '/api/lab-posts';

class LabPostRemoteDataSource {
  const LabPostRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getPosts(Map<String, Object?> query) async =>
      (await _dio.get<Map<String, dynamic>>(_base, queryParameters: query)).data!;

  Future<List<dynamic>> getSimilar(Map<String, Object?> query) async =>
      (await _dio.get<List<dynamic>>('$_base/similar', queryParameters: query)).data!;

  Future<Map<String, dynamic>> getPost(String id) async => (await _dio.get<Map<String, dynamic>>(_post(id))).data!;

  Future<Map<String, dynamic>> create(Map<String, Object?> body) async =>
      (await _dio.post<Map<String, dynamic>>(_base, data: body)).data!;

  Future<void> update(String id, Map<String, Object?> body) => _dio.put<void>(_post(id), data: body);

  // 글의 id는 주소에서 올 수 있다
  String _post(String id) => '$_base/${Uri.encodeComponent(id)}';
}
