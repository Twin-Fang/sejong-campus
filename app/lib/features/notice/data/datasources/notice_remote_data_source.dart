import 'package:dio/dio.dart';

class NoticeRemoteDataSource {
  const NoticeRemoteDataSource(this._dio);

  // ponytail: 첫 50건만 받는다. 더 보여 줘야 하면 page를 넘기는 이어 받기로 바꾼다
  static const _pageSize = 50;

  final Dio _dio;

  Future<List<dynamic>> getNotices(String? category) async {
    final page = await _dio.get<Map<String, dynamic>>(
      '/api/notices',
      queryParameters: {'size': _pageSize, 'category': ?category},
    );
    return page.data!['content'] as List<dynamic>;
  }

  Future<Map<String, dynamic>> getNotice(String id) => _get('/api/notices/${Uri.encodeComponent(id)}');

  Future<List<dynamic>> getSimilar(String id) async =>
      (await _dio.get<List<dynamic>>('/api/notices/${Uri.encodeComponent(id)}/similar')).data!;

  Future<Map<String, dynamic>> getEligibility(String id) =>
      _get('/api/me/notices/${Uri.encodeComponent(id)}/eligibility');

  Future<void> putView(String id) => _dio.put<void>('/api/me/views/${Uri.encodeComponent(id)}');

  Future<Map<String, dynamic>> _get(String path) async => (await _dio.get<Map<String, dynamic>>(path)).data!;
}
