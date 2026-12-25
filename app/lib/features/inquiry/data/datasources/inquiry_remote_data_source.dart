import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';

class InquiryRemoteDataSource {
  const InquiryRemoteDataSource(this._dio);

  static const _inquiries = '/api/inquiries';

  final Dio _dio;

  Future<Map<String, dynamic>> getInquiries(int size) async =>
      (await _dio.get<Map<String, dynamic>>(_inquiries, queryParameters: {'size': size})).data!;

  Future<Map<String, dynamic>> getInquiry(String id) async =>
      (await _dio.get<Map<String, dynamic>>(_inquiry(id))).data!;

  Future<Map<String, dynamic>> create(Map<String, Object?> body) async =>
      (await _dio.post<Map<String, dynamic>>(_inquiries, data: body)).data!;

  Future<Map<String, dynamic>> uploadImage(String path, String name) async {
    final form = FormData.fromMap({'file': await MultipartFile.fromFile(path, filename: name)});
    return (await _dio.post<Map<String, dynamic>>(
      '/api/files',
      queryParameters: {'purpose': 'INQUIRY_IMAGE'},
      data: form,
    )).data!;
  }

  Future<Uint8List> getImage(String id, String imageId) =>
      getBytes(_dio, '${_inquiry(id)}/images/${Uri.encodeComponent(imageId)}/content');

  // id는 알림의 주소에서 올 수 있다
  String _inquiry(String id) => '$_inquiries/${Uri.encodeComponent(id)}';
}
