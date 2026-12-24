import 'package:dio/dio.dart';

class CampusRemoteDataSource {
  const CampusRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<dynamic>> getEvents() => _list('/api/campus/events');

  Future<List<dynamic>> getBuildings() => _list('/api/campus/buildings');

  Future<List<dynamic>> getFacilities() => _list('/api/campus/facilities');

  Future<List<dynamic>> getNotices(String building) =>
      _list('/api/campus/buildings/${Uri.encodeComponent(building)}/notices');

  Future<List<dynamic>> _list(String path) async => (await _dio.get<List<dynamic>>(path)).data!;
}
