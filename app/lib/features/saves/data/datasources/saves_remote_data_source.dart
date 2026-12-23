import 'package:dio/dio.dart';

class SavesRemoteDataSource {
  const SavesRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<dynamic>> getSaves() async => (await _dio.get<List<dynamic>>('/api/me/saves')).data!;

  Future<void> putSave(String id) => _dio.put<void>(_path(id));

  Future<void> deleteSave(String id) => _dio.delete<void>(_path(id));

  String _path(String id) => '/api/me/saves/${Uri.encodeComponent(id)}';
}
