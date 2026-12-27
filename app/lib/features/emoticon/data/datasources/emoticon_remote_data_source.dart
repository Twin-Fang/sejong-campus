import 'dart:typed_data';

import 'package:dio/dio.dart';

const _packs = '/api/emoticon-packs';
const _mine = '/api/me/emoticon-packs';
const _applications = '/api/me/emoticon-applications';

class EmoticonRemoteDataSource {
  const EmoticonRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getPacks(String sort, int page) async =>
      (await _dio.get<Map<String, dynamic>>(_packs, queryParameters: {'sort': sort, 'page': page})).data!;

  Future<Map<String, dynamic>> getPack(String id) async =>
      (await _dio.get<Map<String, dynamic>>('$_packs/${Uri.encodeComponent(id)}')).data!;

  Future<List<dynamic>> getUsable() async => (await _dio.get<List<dynamic>>(_mine)).data!;

  Future<void> receive(String id) => _dio.put<void>('$_mine/$id');

  Future<void> remove(String id) => _dio.delete<void>('$_mine/$id');

  Future<void> reorder(List<String> ids) => _dio.put<void>(_mine, data: {'packIds': ids});

  Future<List<dynamic>> getApplications() async => (await _dio.get<List<dynamic>>(_applications)).data!;

  Future<Map<String, dynamic>> uploadImage(String fileName, Uint8List bytes) async =>
      (await _dio.post<Map<String, dynamic>>(
        '/api/files',
        data: FormData.fromMap({
          'purpose': 'EMOTICON_IMAGE',
          'file': MultipartFile.fromBytes(bytes, filename: fileName),
        }),
      )).data!;

  Future<void> create(Map<String, dynamic> body) => _dio.post<void>(_applications, data: body);

  Future<void> update(String id, Map<String, dynamic> body) => _dio.put<void>('$_applications/$id', data: body);

  Future<void> takeDown(String id) => _dio.delete<void>('$_applications/$id');
}
