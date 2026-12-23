import 'package:dio/dio.dart';

class MarketRemoteDataSource {
  const MarketRemoteDataSource(this._dio);

  static const _items = '/api/market/items';
  static const _community = '/api/community';

  final Dio _dio;

  Future<Map<String, dynamic>> getItems(String query, bool onSaleOnly, int page) =>
      _get(_items, {'query': query, 'onSaleOnly': onSaleOnly, 'page': page});

  Future<Map<String, dynamic>> getItem(String id) => _get('$_items/${Uri.encodeComponent(id)}');

  Future<Map<String, dynamic>> create(Map<String, Object?> body) async =>
      (await _dio.post<Map<String, dynamic>>(_items, data: body)).data!;

  Future<void> update(String id, Map<String, Object?> body) =>
      _dio.put<void>('$_items/${Uri.encodeComponent(id)}', data: body);

  Future<void> setStatus(String id, String status) =>
      _dio.put<void>('$_items/${Uri.encodeComponent(id)}/status', data: {'status': status});

  Future<void> delete(String id) => _dio.delete<void>('$_items/${Uri.encodeComponent(id)}');

  Future<Map<String, dynamic>> uploadImage(String path, String name) async {
    final form = FormData.fromMap({'file': await MultipartFile.fromFile(path, filename: name)});
    return (await _dio.post<Map<String, dynamic>>(
      '/api/files',
      queryParameters: {'purpose': 'MARKET_IMAGE'},
      data: form,
    )).data!;
  }

  Future<Map<String, dynamic>> getMe() => _get('/api/me');

  Future<void> consent() => _dio.put<void>('$_community/consent');

  Future<List<dynamic>> getComments(String postId) async =>
      (await _dio.get<List<dynamic>>('$_community/posts/${Uri.encodeComponent(postId)}/comments')).data!;

  Future<void> addComment(String postId, String content, String display) => _dio.post<void>(
    '$_community/posts/${Uri.encodeComponent(postId)}/comments',
    data: {'parentId': null, 'content': content, 'authorDisplay': display},
  );

  Future<void> deleteComment(String id) => _dio.delete<void>('$_community/comments/${Uri.encodeComponent(id)}');

  Future<void> report(String target, String id, String reason) =>
      _dio.put<void>('$_community/$target/${Uri.encodeComponent(id)}/report', data: {'reason': reason});

  Future<void> block(String target, String id) =>
      _dio.put<void>('$_community/$target/${Uri.encodeComponent(id)}/block');

  Future<Map<String, dynamic>> _get(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>(path, queryParameters: query)).data!;
}
