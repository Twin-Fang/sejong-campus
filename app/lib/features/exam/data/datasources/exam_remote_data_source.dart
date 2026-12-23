import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

class ExamRemoteDataSource {
  const ExamRemoteDataSource(this._dio);

  static const _root = '/api/exams';

  final Dio _dio;

  Future<Map<String, dynamic>> getExams(Map<String, dynamic> query) => _get(_root, query);

  Future<Map<String, dynamic>> getExam(String id) => _get(_path(id));

  Future<Uint8List> getPreview(String id) => _bytes('${_path(id)}/preview');

  Future<Uint8List> getFile(String id, String fileId) =>
      _bytes('${_path(id)}/files/${Uri.encodeComponent(fileId)}/content');

  Future<Map<String, dynamic>> getCourses() => _get('/api/course-reviews/writable');

  Future<List<dynamic>> getInstructors(String courseNumber) async =>
      (await _dio.get<List<dynamic>>('/api/course-reviews/writable/${Uri.encodeComponent(courseNumber)}/instructors'))
          .data!;

  Future<Map<String, dynamic>> upload(String name, Uint8List bytes) async => (await _dio.post<Map<String, dynamic>>(
    '/api/files',
    data: FormData.fromMap({'purpose': 'EXAM_MATERIAL', 'file': MultipartFile.fromBytes(bytes, filename: name)}),
  )).data!;

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async =>
      (await _dio.post<Map<String, dynamic>>(_root, data: body)).data!;

  Future<void> setOnSale(String id, bool onSale) => _dio.put<void>('${_path(id)}/sale', data: {'onSale': onSale});

  Future<void> purchase(String id) => _dio.post<void>('${_path(id)}/purchase');

  Future<void> setLike(String id, bool liked) =>
      liked ? _dio.put<void>('${_path(id)}/like') : _dio.delete<void>('${_path(id)}/like');

  Future<void> report(String id, String reason) => _dio.post<void>('${_path(id)}/reports', data: {'reason': reason});

  Future<List<dynamic>> findTakedownTargets(String query) async =>
      (await _dio.get<List<dynamic>>('/api/exam-takedowns/materials', queryParameters: {'query': query})).data!;

  Future<void> requestTakedown(Map<String, dynamic> body) => _dio.post<void>('/api/exam-takedowns', data: body);

  String _path(String id) => '$_root/${Uri.encodeComponent(id)}';

  Future<Map<String, dynamic>> _get(String path, [Map<String, dynamic>? query]) async =>
      (await _dio.get<Map<String, dynamic>>(path, queryParameters: query)).data!;

  Future<Uint8List> _bytes(String path) async {
    try {
      return (await _dio.get<Uint8List>(path, options: Options(responseType: ResponseType.bytes))).data!;
    } on DioException catch (error) {
      // 바이트로 받으면 오류 안내({reason, message})도 바이트로 온다. 풀어야 서버의 문구가 보인다
      final response = error.response;
      final body = response?.data;
      if (response == null || body is! List<int>) rethrow;
      final Object? decoded;
      try {
        decoded = jsonDecode(utf8.decode(body));
      } on FormatException {
        throw error; // 앞단이 낸 오류는 JSON이 아니다
      }
      throw error.copyWith(
        response: Response<dynamic>(
          requestOptions: response.requestOptions,
          statusCode: response.statusCode,
          data: decoded,
        ),
      );
    }
  }
}
