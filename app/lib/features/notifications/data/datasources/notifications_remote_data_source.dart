import 'package:dio/dio.dart';

const _root = '/api/me/notifications';
// 30일이 지나면 지워지고 하루에 몇 개만 와서 한 번에 받는다
const _size = 100;

class NotificationsRemoteDataSource {
  const NotificationsRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getNotifications() => _get('', {'size': _size});

  Future<Map<String, dynamic>> getNotification(String id) => _get('/${Uri.encodeComponent(id)}');

  Future<Map<String, dynamic>> getUnreadCount() => _get('/unread-count');

  Future<void> putRead(String id) => _dio.put<void>('$_root/${Uri.encodeComponent(id)}/read');

  Future<void> putReadAll() => _dio.put<void>('$_root/read');

  Future<Map<String, dynamic>> getSettings() => _get('/settings');

  Future<Map<String, dynamic>> patchSettings(Map<String, dynamic> body) async =>
      (await _dio.patch<Map<String, dynamic>>('$_root/settings', data: body)).data!;

  Future<Map<String, dynamic>> _get(String path, [Map<String, dynamic>? query]) async =>
      (await _dio.get<Map<String, dynamic>>('$_root$path', queryParameters: query)).data!;
}
