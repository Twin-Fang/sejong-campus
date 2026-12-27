import 'package:dio/dio.dart';

class CampusGuideRemoteDataSource {
  const CampusGuideRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<dynamic>> getGraduateSchools() => _list('/api/campus/graduate-schools');

  Future<List<dynamic>> getGraduateNotices(String name) =>
      _list('/api/campus/graduate-schools/notices', {'name': name});

  Future<List<dynamic>> getProfessors() => _list('/api/campus/professors');

  Future<List<dynamic>> getSimilarProfessorIds(String query) =>
      _list('/api/campus/professors/similar', {'query': query});

  Future<Map<String, dynamic>> getProfessor(String id) async =>
      (await _dio.get<Map<String, dynamic>>('/api/campus/professors/${Uri.encodeComponent(id)}')).data!;

  Future<List<dynamic>> getCafeterias() => _list('/api/campus/cafeterias');

  Future<List<dynamic>> _list(String path, [Map<String, dynamic>? query]) async =>
      (await _dio.get<List<dynamic>>(path, queryParameters: query)).data!;
}
