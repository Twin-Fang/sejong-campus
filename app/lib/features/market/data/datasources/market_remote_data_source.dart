import 'package:dio/dio.dart';

class MarketRemoteDataSource {
  const MarketRemoteDataSource(this._dio);

  static const _items = '/api/market/items';

  final Dio _dio;

  Future<Map<String, dynamic>> getItems(Map<String, Object?> query) => _get(_items, query);

  Future<List<dynamic>> getSimilar(Map<String, Object?> query) async =>
      (await _dio.get<List<dynamic>>('$_items/similar', queryParameters: query)).data!;

  Future<Map<String, dynamic>> getMine(Map<String, Object?> query) => _get('$_items/mine', query);

  Future<Map<String, dynamic>> getJoined(Map<String, Object?> query) => _get('$_items/joined', query);

  Future<Map<String, dynamic>> getLiked(Map<String, Object?> query) => _get('$_items/liked', query);

  Future<List<dynamic>> getItemsLike(String id) async => (await _dio.get<List<dynamic>>('${_item(id)}/similar')).data!;

  Future<Map<String, dynamic>> getItem(String id) => _get(_item(id));

  Future<Map<String, dynamic>> create(Map<String, Object?> body) async =>
      (await _dio.post<Map<String, dynamic>>(_items, data: body)).data!;

  Future<void> update(String id, Map<String, Object?> body) => _dio.put<void>(_item(id), data: body);

  Future<void> setStatus(String id, String status) => _dio.put<void>('${_item(id)}/status', data: {'status': status});

  Future<void> join(String id) => _dio.put<void>('${_item(id)}/participation');

  Future<void> leave(String id) => _dio.delete<void>('${_item(id)}/participation');

  Future<void> select(String id, String participantId) =>
      _dio.put<void>('${_item(id)}/participants/$participantId/selection');

  Future<Map<String, dynamic>> openChat(String id) async =>
      (await _dio.post<Map<String, dynamic>>('${_item(id)}/chat')).data!;

  Future<void> delete(String id) => _dio.delete<void>(_item(id));

  Future<Map<String, dynamic>> uploadImage(String path, String name) async {
    final form = FormData.fromMap({'file': await MultipartFile.fromFile(path, filename: name)});
    return (await _dio.post<Map<String, dynamic>>(
      '/api/files',
      queryParameters: {'purpose': 'MARKET_IMAGE'},
      data: form,
    )).data!;
  }

  // 글의 id는 주소에서 올 수 있다
  String _item(String id) => '$_items/${Uri.encodeComponent(id)}';

  Future<Map<String, dynamic>> _get(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>(path, queryParameters: query)).data!;
}
