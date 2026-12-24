import 'package:dio/dio.dart';

class EvaluationRemoteDataSource {
  const EvaluationRemoteDataSource(this._dio);

  static const _base = '/api/me/evaluations';
  // 초안은 AI를, 등록은 학교를 여러 번 기다린다
  static final _slow = Options(receiveTimeout: const Duration(seconds: 60));

  final Dio _dio;

  Future<Map<String, dynamic>> getEvaluations() async => (await _dio.get<Map<String, dynamic>>(_base)).data!;

  Future<Map<String, dynamic>> getForm(String courseNumber, String section) async =>
      (await _dio.get<Map<String, dynamic>>(_one(courseNumber, section))).data!;

  Future<Map<String, dynamic>> draft(String courseNumber, String section) async =>
      (await _dio.post<Map<String, dynamic>>('${_one(courseNumber, section)}/draft', options: _slow)).data!;

  Future<void> submitSurvey(String courseNumber, String section, Map<String, dynamic> body) =>
      _dio.post<void>('${_one(courseNumber, section)}/survey', data: body, options: _slow);

  Future<void> submitOpinion(String courseNumber, String section, Map<String, dynamic> body) =>
      _dio.post<void>('${_one(courseNumber, section)}/opinion', data: body, options: _slow);

  String _one(String courseNumber, String section) =>
      '$_base/${Uri.encodeComponent(courseNumber)}/${Uri.encodeComponent(section)}';
}
