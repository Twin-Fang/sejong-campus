import 'package:dio/dio.dart';

class KnowledgeRemoteDataSource {
  const KnowledgeRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getActivity() => _get('/api/me/activity');

  Future<Map<String, dynamic>> getNotice(String id) => _get('/api/notices/${Uri.encodeComponent(id)}');

  Future<Map<String, dynamic>> getEligibility(String id) =>
      _get('/api/me/notices/${Uri.encodeComponent(id)}/eligibility');

  Future<void> putSave(String id) => _dio.put<void>('/api/me/saves/${Uri.encodeComponent(id)}');

  Future<void> deleteSave(String id) => _dio.delete<void>('/api/me/saves/${Uri.encodeComponent(id)}');

  Future<Map<String, dynamic>> _get(String path) async => (await _dio.get<Map<String, dynamic>>(path)).data!;
}
