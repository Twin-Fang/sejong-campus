import 'package:dio/dio.dart';

class FriendRemoteDataSource {
  const FriendRemoteDataSource(this._dio);

  static const _path = '/api/friends';

  final Dio _dio;

  /// [path]는 /api/friends 뒤의 주소다.
  Future<T> get<T>(String path) async => (await _dio.get<T>('$_path$path')).data!;

  Future<T> post<T>(String path, [Map<String, Object?>? body]) async =>
      (await _dio.post<T>('$_path$path', data: body)).data!;

  Future<Map<String, dynamic>> accept(String memberId) async =>
      (await _dio.put<Map<String, dynamic>>('$_path/requests/$memberId/accept')).data!;

  Future<void> block(String memberId) => _dio.put<void>('$_path/$memberId/block');

  Future<void> remove(String memberId) => _dio.delete<void>('$_path/$memberId');
}
