import 'dart:typed_data';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/emoticon.dart';
import '../../domain/repositories/emoticon_repository.dart';
import '../datasources/emoticon_remote_data_source.dart';
import '../models/emoticon_models.dart';

class EmoticonRepositoryImpl implements EmoticonRepository {
  const EmoticonRepositoryImpl(this._remote);

  final EmoticonRemoteDataSource _remote;

  @override
  Future<EmoticonPackPage> getPacks(EmoticonSort sort, int page) =>
      guardRequest(() async => emoticonPackPageFromJson(await _remote.getPacks(sort.code, page)));

  @override
  Future<EmoticonPack> getPack(String id) => guardRequest(() async => emoticonPackFromJson(await _remote.getPack(id)));

  @override
  Future<List<EmoticonPack>> getUsable() => guardRequest(
    () async => [for (final row in await _remote.getUsable()) emoticonPackFromJson(row as Map<String, dynamic>)],
  );

  @override
  Future<void> receive(String id) => guardRequest(() => _remote.receive(id));

  @override
  Future<void> remove(String id) => guardRequest(() => _remote.remove(id));

  @override
  Future<void> reorder(List<String> ids) => guardRequest(() => _remote.reorder(ids));

  @override
  Future<List<MyEmoticonPack>> getApplications() => guardRequest(
    () async => [
      for (final row in await _remote.getApplications()) myEmoticonPackFromJson(row as Map<String, dynamic>),
    ],
  );

  @override
  Future<({String id, String url})> uploadImage(String fileName, Uint8List bytes) => guardRequest(() async {
    final file = await _remote.uploadImage(fileName, bytes);
    return (id: file['id'] as String, url: file['url'] as String);
  });

  @override
  Future<void> apply(String? id, EmoticonPackDraft draft) => guardRequest(() {
    final body = emoticonPackRequestJson(draft);
    return id == null ? _remote.create(body) : _remote.update(id, body);
  });

  @override
  Future<void> takeDown(String id) => guardRequest(() => _remote.takeDown(id));
}
