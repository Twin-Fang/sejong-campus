import 'package:dio/dio.dart';

class TimetableRemoteDataSource {
  const TimetableRemoteDataSource(this._dio);

  static const _path = '/api/me/timetables';

  final Dio _dio;

  Future<Map<String, dynamic>> getTimetables() async => (await _dio.get<Map<String, dynamic>>(_path)).data!;

  Future<Map<String, dynamic>> searchLectures(int year, String termCode, String query) async =>
      (await _dio.get<Map<String, dynamic>>(
        '$_path/lectures',
        queryParameters: {'year': year, 'termCode': termCode, 'query': query},
      )).data!;

  Future<Map<String, dynamic>> save(String? id, Map<String, dynamic> body) async {
    final response = id == null
        ? await _dio.post<Map<String, dynamic>>(_path, data: body)
        : await _dio.put<Map<String, dynamic>>('$_path/${Uri.encodeComponent(id)}', data: body);
    return response.data!;
  }

  Future<Map<String, dynamic>> startWizard(int year, String termCode) async => (await _dio.get<Map<String, dynamic>>(
    '$_path/wizard',
    queryParameters: {'year': year, 'termCode': termCode},
  )).data!;

  // AI가 글을 읽는 동안 기다린다
  Future<Map<String, dynamic>> readWish(Map<String, dynamic> body) async => (await _dio.post<Map<String, dynamic>>(
    '$_path/wizard/condition',
    data: body,
    options: Options(receiveTimeout: const Duration(seconds: 60)),
  )).data!;

  Future<Map<String, dynamic>> plan(Map<String, dynamic> body) async =>
      (await _dio.post<Map<String, dynamic>>('$_path/wizard', data: body)).data!;

  Future<void> delete(String id) => _dio.delete<void>('$_path/${Uri.encodeComponent(id)}');
}
