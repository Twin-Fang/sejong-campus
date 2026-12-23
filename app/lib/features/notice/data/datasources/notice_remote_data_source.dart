import 'package:dio/dio.dart';

class NoticeRemoteDataSource {
  const NoticeRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getNotice(String id) => _get('/api/notices/${Uri.encodeComponent(id)}');

  Future<Map<String, dynamic>> getEligibility(String id) =>
      _get('/api/me/notices/${Uri.encodeComponent(id)}/eligibility');

  Future<void> putView(String id) => _dio.put<void>('/api/me/views/${Uri.encodeComponent(id)}');

  Future<Map<String, dynamic>> _get(String path) async => (await _dio.get<Map<String, dynamic>>(path)).data!;
}
