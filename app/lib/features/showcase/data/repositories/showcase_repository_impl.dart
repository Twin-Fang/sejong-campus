import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/showcase.dart';
import '../../domain/repositories/showcase_repository.dart';
import '../datasources/showcase_remote_data_source.dart';
import '../models/showcase_model.dart';

class ShowcaseRepositoryImpl implements ShowcaseRepository {
  const ShowcaseRepositoryImpl(this._remote);

  final ShowcaseRemoteDataSource _remote;

  @override
  Future<ShowcaseList> getShowcases() => guardRequest(() async => showcaseListFromJson(await _remote.getShowcases()));

  @override
  Future<Showcase> getShowcase(String id) => guardRequest(() async => showcaseFromJson(await _remote.getShowcase(id)));

  @override
  Future<void> recordImpression(String adId) => _record(() => _remote.postImpression(adId));

  @override
  Future<void> recordClick(String adId) => _record(() => _remote.postClick(adId));

  // 집계는 화면과 상관없어 알리지 않는다
  Future<void> _record(Future<void> Function() request) async {
    try {
      await request();
    } on DioException {
      return;
    }
  }

  @override
  Future<List<MyShowcase>> getMine() => guardRequest(
    () async => [for (final row in await _remote.getMine()) myShowcaseFromJson(row as Map<String, dynamic>)],
  );

  @override
  Future<String> uploadImage(String fileName, Uint8List bytes) =>
      guardRequest(() async => (await _remote.uploadImage(fileName, bytes))['id'] as String);

  @override
  Future<void> save(String? id, ShowcaseDraft draft) => guardRequest(() {
    final body = showcaseRequestJson(draft);
    return id == null ? _remote.create(body) : _remote.update(id, body);
  });

  @override
  Future<void> delete(String id) => guardRequest(() => _remote.delete(id));
}
