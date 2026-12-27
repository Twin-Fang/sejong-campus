import 'package:dio/dio.dart';

class ReviewRemoteDataSource {
  const ReviewRemoteDataSource(this._dio);

  static const _base = '/api/course-reviews';

  final Dio _dio;

  Future<Map<String, dynamic>> searchCourses(String query, int page) =>
      _get('$_base/courses', {'query': query, 'page': page});

  Future<Map<String, dynamic>> getReviews(String courseNumber, String instructor, int page) =>
      _get(_base, {'courseNumber': courseNumber, 'instructor': instructor, 'page': page});

  Future<Map<String, dynamic>> getSummary(String courseNumber, String instructor) =>
      _get('$_base/summary', {'courseNumber': courseNumber, 'instructor': instructor});

  Future<Map<String, dynamic>> getRecent(int page) => _get('$_base/recent', {'page': page});

  Future<Map<String, dynamic>> getOverview(String courseNumber) =>
      _get('$_base/overview', {'courseNumber': courseNumber});

  Future<List<dynamic>> getMine() async => (await _dio.get<List<dynamic>>('$_base/mine')).data!;

  Future<Map<String, dynamic>> getWritable() => _get('$_base/writable');

  Future<List<dynamic>> getInstructors(String courseNumber) async =>
      (await _dio.get<List<dynamic>>('$_base/writable/${Uri.encodeComponent(courseNumber)}/instructors')).data!;

  Future<void> create(Map<String, dynamic> body) => _dio.post<void>(_base, data: body);

  Future<void> update(String id, Map<String, dynamic> body) => _dio.put<void>(_one(id), data: body);

  Future<void> delete(String id) => _dio.delete<void>(_one(id));

  Future<void> like(String id) => _dio.put<void>('${_one(id)}/like');

  Future<void> unlike(String id) => _dio.delete<void>('${_one(id)}/like');

  Future<void> report(String id, String reason) => _dio.post<void>('${_one(id)}/reports', data: {'reason': reason});

  String _one(String id) => '$_base/${Uri.encodeComponent(id)}';

  Future<Map<String, dynamic>> _get(String path, [Map<String, dynamic>? query]) async =>
      (await _dio.get<Map<String, dynamic>>(path, queryParameters: query)).data!;
}
