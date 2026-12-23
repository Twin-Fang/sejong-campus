import 'package:dio/dio.dart';

const _path = '/api/me/notifications/settings';

class NotificationSettingsRemoteDataSource {
  const NotificationSettingsRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> get() async => (await _dio.get<Map<String, dynamic>>(_path)).data!;

  Future<void> patch(Map<String, dynamic> changes) => _dio.patch<void>(_path, data: changes);
}
