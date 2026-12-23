import 'package:dio/dio.dart';

class KnowledgeRemoteDataSource {
  const KnowledgeRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getActivity() async => (await _dio.get<Map<String, dynamic>>('/api/me/activity')).data!;
}
