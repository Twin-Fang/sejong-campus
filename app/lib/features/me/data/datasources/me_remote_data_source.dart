import 'package:dio/dio.dart';

class MeRemoteDataSource {
  const MeRemoteDataSource(this._dio);

  // 성적과 등록금은 서버가 학교 포털에 다녀와서 받으므로 오래 걸린다
  static const _portalTimeout = Duration(seconds: 30);

  // 졸업 계획은 처음에 AI가 만들어 몇 초 넘게 걸린다
  static const _aiTimeout = Duration(seconds: 60);

  final Dio _dio;

  Future<Map<String, dynamic>> getActivity() => _get('/api/me/activity');

  Future<List<dynamic>> getRecommendations() async => (await _dio.get<List<dynamic>>('/api/me/recommendations')).data!;

  Future<void> addInterest(String code) => _dio.post<void>('/api/me/interests', data: {'code': code});

  Future<void> removeInterest(String code) => _dio.delete<void>('/api/me/interests/$code');

  Future<Map<String, dynamic>> getAcademic() => _get('/api/me/academic');

  Future<Map<String, dynamic>> receiveAcademic(String password) async => (await _dio.post<Map<String, dynamic>>(
    '/api/me/academic',
    data: {'password': password},
    options: Options(receiveTimeout: _portalTimeout),
  )).data!;

  Future<void> withdrawAcademicConsent() => _dio.delete<void>('/api/me/academic/consent');

  Future<Map<String, dynamic>> getFinance() => _getFromSchool('/api/me/academic/finance');

  Future<Map<String, dynamic>> getCurrentGrades() => _getFromSchool('/api/me/academic/current-grades');

  Future<Map<String, dynamic>> getGraduationPlan() async => (await _dio.get<Map<String, dynamic>>(
    '/api/me/academic/plan',
    options: Options(receiveTimeout: _aiTimeout),
  )).data!;

  Future<Map<String, dynamic>> getNextCourses() => _get('/api/me/academic/next-courses');

  Future<Map<String, dynamic>> getCredit(int page) async =>
      (await _dio.get<Map<String, dynamic>>('/api/me/credit', queryParameters: {'page': page})).data!;

  Future<Map<String, dynamic>> getInvite() => _get('/api/me/invite');

  Future<Map<String, dynamic>> getMissions() => _get('/api/me/missions');

  Future<Map<String, dynamic>> claimMission(String? id) async =>
      (await _dio.post<Map<String, dynamic>>('/api/me/missions/claims', data: {'id': id})).data!;

  Future<void> openMissionLink(String id) => _dio.post<void>('/api/me/missions/events/$id/open');

  Future<void> enterMissionCode(String id, String code) =>
      _dio.post<void>('/api/me/missions/events/$id/code', data: {'code': code});

  Future<Map<String, dynamic>> getCompetency() => _get('/api/me/competency');

  Future<void> consentCompetency() => _dio.put<void>('/api/me/competency/consent');

  Future<Map<String, dynamic>> _getFromSchool(String path) async =>
      (await _dio.get<Map<String, dynamic>>(path, options: Options(receiveTimeout: _portalTimeout))).data!;

  Future<Map<String, dynamic>> _get(String path) async => (await _dio.get<Map<String, dynamic>>(path)).data!;
}
