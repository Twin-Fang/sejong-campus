import 'package:dio/dio.dart';

import '../models/notice_model.dart';

class NoticeRemoteDataSource {
  const NoticeRemoteDataSource(this._dio);

  // ponytail: 첫 50건만 받는다. 더 보여 줘야 하면 page를 넘기는 이어 받기로 바꾼다
  static const _pageSize = 50;

  final Dio _dio;

  Future<List<NoticeModel>> getNotices({String? category}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api/notices',
      queryParameters: {'size': _pageSize, 'category': ?category},
    );
    final rows = response.data!['content'] as List<dynamic>;
    return [for (final row in rows) NoticeModel.fromJson(row as Map<String, dynamic>)];
  }
}
