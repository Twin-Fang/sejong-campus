import 'package:dio/dio.dart';

class ReadingRoomRemoteDataSource {
  const ReadingRoomRemoteDataSource(this._dio);

  static const _path = '/api/spaces/reading-rooms';

  // 서버가 학교에 다녀와서 답하므로 오래 걸린다
  static final _schoolOptions = Options(receiveTimeout: const Duration(seconds: 30));

  final Dio _dio;

  Future<List<dynamic>> getRooms() async => (await _dio.get<List<dynamic>>(_path, options: _schoolOptions)).data!;

  Future<Map<String, dynamic>> getMap(int id) async =>
      (await _dio.get<Map<String, dynamic>>('$_path/$id', options: _schoolOptions)).data!;

  Future<Map<String, dynamic>> getMySeat() async =>
      (await _dio.get<Map<String, dynamic>>('/api/me/spaces/seat', options: _schoolOptions)).data!;
}
