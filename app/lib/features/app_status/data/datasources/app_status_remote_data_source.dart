import 'package:dio/dio.dart';

class AppStatusRemoteDataSource {
  const AppStatusRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getStatus() async => (await _dio.get<Map<String, dynamic>>('/api/app/status')).data!;
}
