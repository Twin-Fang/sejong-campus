import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';

class ExamRemoteDataSource {
  const ExamRemoteDataSource(this._dio);

  static const _root = '/api/exams';

  final Dio _dio;

  Future<Map<String, dynamic>> getExams(Map<String, dynamic> query) => _get(_root, query);

  Future<Map<String, dynamic>> getExam(String id) => _get(_path(id));

  Future<Uint8List> getPreview(String id) => getBytes(_dio, '${_path(id)}/preview');

  Future<Uint8List> getFile(String id, String fileId) =>
      getBytes(_dio, '${_path(id)}/files/${Uri.encodeComponent(fileId)}/content');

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

  Future<void> purchase(String id, int price) =>
      _dio.post<void>('${_path(id)}/purchase', queryParameters: {'price': price});

  Future<void> setRating(String id, String rating, bool on) =>
      on ? _dio.put<void>('${_path(id)}/$rating') : _dio.delete<void>('${_path(id)}/$rating');

  Future<void> report(String id, String reason) => _dio.post<void>('${_path(id)}/reports', data: {'reason': reason});

  Future<void> requestRefund(String id, String reason, String detail) =>
      _dio.post<void>('${_path(id)}/refund', data: {'reason': reason, 'detail': detail});

  Future<List<dynamic>> findTakedownTargets(String query) async =>
      (await _dio.get<List<dynamic>>('/api/exam-takedowns/materials', queryParameters: {'query': query})).data!;

  Future<void> requestTakedown(Map<String, dynamic> body) => _dio.post<void>('/api/exam-takedowns', data: body);

  String _path(String id) => '$_root/${Uri.encodeComponent(id)}';

  Future<Map<String, dynamic>> _get(String path, [Map<String, dynamic>? query]) async =>
      (await _dio.get<Map<String, dynamic>>(path, queryParameters: query)).data!;
}
