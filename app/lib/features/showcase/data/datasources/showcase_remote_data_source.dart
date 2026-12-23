import 'dart:typed_data';

import 'package:dio/dio.dart';

class ShowcaseRemoteDataSource {
  const ShowcaseRemoteDataSource(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getShowcases() => _get('/api/showcases');

  Future<Map<String, dynamic>> getShowcase(String id) => _get('/api/showcases/${Uri.encodeComponent(id)}');

  Future<void> postImpression(String adId) =>
      _dio.post<void>('/api/showcases/ads/${Uri.encodeComponent(adId)}/impressions');

  Future<void> postClick(String adId) => _dio.post<void>('/api/showcases/ads/${Uri.encodeComponent(adId)}/clicks');

  Future<List<dynamic>> getMine() async => (await _dio.get<List<dynamic>>('/api/me/showcases')).data!;

  Future<Map<String, dynamic>> uploadImage(String fileName, Uint8List bytes) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/files',
      data: FormData.fromMap({'purpose': 'SHOWCASE_IMAGE', 'file': MultipartFile.fromBytes(bytes, filename: fileName)}),
    );
    return response.data!;
  }

  Future<void> create(Map<String, dynamic> body) => _dio.post<void>('/api/me/showcases', data: body);

  Future<void> update(String id, Map<String, dynamic> body) =>
      _dio.put<void>('/api/me/showcases/${Uri.encodeComponent(id)}', data: body);

  Future<void> delete(String id) => _dio.delete<void>('/api/me/showcases/${Uri.encodeComponent(id)}');

  Future<Map<String, dynamic>> _get(String path) async => (await _dio.get<Map<String, dynamic>>(path)).data!;
}
