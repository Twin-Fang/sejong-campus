import 'package:dio/dio.dart';

class HomeRemoteDataSource {
  const HomeRemoteDataSource(this._dio);

  static const _openPageSize = 10;
  // 학교 밖 추천은 서버가 AI에게 골라 달라고 해서 하루 첫 요청이 오래 걸린다
  static const _pickTimeout = Duration(seconds: 60);

  final Dio _dio;

  Future<List<dynamic>> getUpcoming() => _list('/api/notices/upcoming');

  Future<List<dynamic>> getCampusEvents() => _list('/api/campus/events');

  Future<Map<String, dynamic>> getOpenPage(
    int page,
    String? category,
    String? department, {
    bool departmentOnly = false,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/notices/open',
      queryParameters: {
        'page': page,
        'size': _openPageSize,
        'category': ?category,
        'department': ?department,
        if (departmentOnly) 'departmentOnly': true,
      },
    );
    return response.data!;
  }

  Future<List<dynamic>> getOpenCategories(String? department) async {
    final response = await _dio.get<List<dynamic>>(
      '/api/notices/open/categories',
      queryParameters: {'department': ?department},
    );
    return response.data!;
  }

  Future<List<dynamic>> getLabRecruits() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/lab-posts',
      queryParameters: {'type': 'RECRUIT', 'openOnly': true, 'size': _openPageSize},
    );
    return response.data!['content'] as List<dynamic>;
  }

  Future<List<dynamic>> getRecommendations() => _list('/api/me/recommendations');

  Future<List<dynamic>> getPicks(String path) async {
    final response = await _dio.get<List<dynamic>>(
      '/api/me/recommendations/$path',
      options: Options(receiveTimeout: _pickTimeout),
    );
    return response.data!;
  }

  Future<void> addInterest(String code) => _dio.post<void>('/api/me/interests', data: {'code': code});

  Future<List<dynamic>> _list(String path) async => (await _dio.get<List<dynamic>>(path)).data!;
}
