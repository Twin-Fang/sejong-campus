import 'package:dio/dio.dart';

class ClassicRemoteDataSource {
  const ClassicRemoteDataSource(this._dio);

  static const _path = '/api/me/classics';

  // 서버가 학교에 다녀와서 답하므로 오래 걸린다
  static final _schoolOptions = Options(receiveTimeout: const Duration(seconds: 30));

  final Dio _dio;

  Future<Map<String, dynamic>> getProgress() async =>
      (await _dio.get<Map<String, dynamic>>(_path, options: _schoolOptions)).data!;

  Future<List<dynamic>> getBooks() async =>
      (await _dio.get<List<dynamic>>('$_path/books', options: _schoolOptions)).data!;

  Future<List<dynamic>> getExams() async =>
      (await _dio.get<List<dynamic>>('$_path/exams', options: _schoolOptions)).data!;

  Future<Map<String, dynamic>> reserve(Map<String, dynamic> body) async =>
      (await _dio.post<Map<String, dynamic>>('$_path/reservations', data: body, options: _schoolOptions)).data!;

  Future<void> cancel(String id) =>
      _dio.delete<void>('$_path/reservations/${Uri.encodeComponent(id)}', options: _schoolOptions);
}
