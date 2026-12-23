import 'package:dio/dio.dart';

class MeRemoteDataSource {
  const MeRemoteDataSource(this._dio);

  // 성적은 서버가 학교 포털에 다녀와서 받으므로 오래 걸린다
  static const _portalTimeout = Duration(seconds: 30);

  final Dio _dio;

  Future<Map<String, dynamic>> getActivity() => _get('/api/me/activity');

  Future<List<dynamic>> getRecommendations() async => (await _dio.get<List<dynamic>>('/api/me/recommendations')).data!;

  Future<void> addInterest(String code) => _dio.post<void>('/api/me/interests', data: {'code': code});

  Future<Map<String, dynamic>> getAcademic() => _get('/api/me/academic');

  Future<Map<String, dynamic>> receiveAcademic(String password) async => (await _dio.post<Map<String, dynamic>>(
    '/api/me/academic',
    data: {'password': password},
    options: Options(receiveTimeout: _portalTimeout),
  )).data!;

  Future<void> withdrawAcademicConsent() => _dio.delete<void>('/api/me/academic/consent');

  Future<Map<String, dynamic>> getCompetency() => _get('/api/me/competency');

  Future<void> consentCompetency() => _dio.put<void>('/api/me/competency/consent');

  Future<Map<String, dynamic>> _get(String path) async => (await _dio.get<Map<String, dynamic>>(path)).data!;
}
