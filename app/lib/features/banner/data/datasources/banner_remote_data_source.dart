import 'package:dio/dio.dart';

class BannerRemoteDataSource {
  const BannerRemoteDataSource(this._dio);

  static const _root = '/api/banners';

  final Dio _dio;

  Future<List<dynamic>> getBanners(String place) async =>
      (await _dio.get<List<dynamic>>(_root, queryParameters: {'place': place})).data!;

  Future<void> addImpression(String id) => _dio.post<void>('$_root/$id/impressions');

  Future<void> addClick(String id) => _dio.post<void>('$_root/$id/clicks');
}
