import 'package:dio/dio.dart';

class SpaceRemoteDataSource {
  const SpaceRemoteDataSource(this._dio);

  static const _path = '/api/spaces';
  static const _reservationsPath = '/api/me/spaces/reservations';

  // 서버가 학교에 다녀와서 답하므로 오래 걸린다
  static final _schoolOptions = Options(receiveTimeout: const Duration(seconds: 30));

  final Dio _dio;

  Future<List<dynamic>> getDays(String kind) async =>
      (await _dio.get<List<dynamic>>('$_path/days', queryParameters: {'kind': kind})).data!;

  Future<List<dynamic>> getRooms(String kind, String date) async => (await _dio.get<List<dynamic>>(
    '$_path/rooms',
    queryParameters: {'kind': kind, 'date': date},
    options: _schoolOptions,
  )).data!;

  Future<Map<String, dynamic>> getReservations() async =>
      (await _dio.get<Map<String, dynamic>>(_reservationsPath, options: _schoolOptions)).data!;

  Future<Map<String, dynamic>> reserve(Map<String, dynamic> body) async =>
      (await _dio.post<Map<String, dynamic>>(_reservationsPath, data: body, options: _schoolOptions)).data!;

  Future<void> cancel(String id) =>
      _dio.delete<void>('$_reservationsPath/${Uri.encodeComponent(id)}', options: _schoolOptions);
}
