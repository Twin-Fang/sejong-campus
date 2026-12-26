import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/gathering.dart';
import '../../domain/repositories/gather_repository.dart';
import '../datasources/gather_remote_data_source.dart';
import '../models/gather_models.dart';

// 내 글은 한 번에 받는다. 서버가 한 번에 주는 가장 큰 수다
const _mineSize = {'size': 100};

class GatherRepositoryImpl implements GatherRepository {
  const GatherRepositoryImpl(this._remote);

  final GatherRemoteDataSource _remote;

  @override
  Future<Gatherings> getItems({
    required List<GatherType> types,
    required String query,
    required bool isSoonFirst,
    required int page,
    required int size,
  }) => guardRequest(
    () async => gatheringsFromJson(
      await _remote.get('', {
        'type': [for (final type in types) type.code].join(','),
        'query': query,
        'soonFirst': isSoonFirst,
        'page': page,
        'size': size,
      }),
    ),
  );

  @override
  Future<List<Gathering>> getMine() =>
      guardRequest(() async => gatheringsFromJson(await _remote.get('/mine', _mineSize)).items);

  @override
  Future<List<Gathering>> getJoined() =>
      guardRequest(() async => gatheringsFromJson(await _remote.get('/joined', _mineSize)).items);

  @override
  Future<GatherDetail> getItem(String id) =>
      guardRequest(() async => gatherDetailFromJson(await _remote.get(_item(id))));

  @override
  Future<List<TaxiPlace>> getTaxiPlaces() => guardRequest(
    () async => [
      for (final row in (await _remote.getList('/taxi-places')).cast<Map<String, dynamic>>())
        (name: row['name'] as String, isCampus: row['campus'] as bool),
    ],
  );

  @override
  Future<TaxiList> getTaxis(String destination) =>
      guardRequest(() async => taxiListFromJson(await _remote.get('/taxis', {'destination': destination})));

  @override
  Future<List<Gathering>> getSimilarTaxis(String destination, DateTime departsAt) => guardRequest(
    () async => gatheringListFromJson(
      await _remote.getList('/taxis/similar', {
        'destination': destination,
        'departsAt': departsAt.toUtc().toIso8601String(),
      }),
    ),
  );

  @override
  Future<String> create(GatherDraft draft) =>
      guardRequest(() async => (await _remote.post('', gatherDraftToJson(draft)))['id'] as String);

  @override
  Future<void> update(String id, GatherDraft draft) =>
      guardRequest(() => _remote.put(_item(id), gatherDraftToJson(draft)));

  @override
  Future<void> close(String id) => guardRequest(() => _remote.put('${_item(id)}/closed'));

  @override
  Future<void> delete(String id) => guardRequest(() => _remote.delete(_item(id)));

  @override
  Future<void> join(String id, {String? roleId, String? message}) =>
      guardRequest(() => _remote.put('${_item(id)}/participation', {'roleId': ?roleId, 'message': ?message}));

  @override
  Future<void> leave(String id) => guardRequest(() => _remote.delete('${_item(id)}/participation'));

  @override
  Future<void> select(String id, List<String> applicantIds) =>
      guardRequest(() => _remote.put('${_item(id)}/selection', {'applicantIds': applicantIds}));

  @override
  Future<void> removeMember(String id, String memberId) =>
      guardRequest(() => _remote.delete('${_item(id)}/members/$memberId'));

  @override
  Future<void> restoreMember(String id, int removalId) =>
      guardRequest(() => _remote.delete('${_item(id)}/removals/$removalId'));

  @override
  Future<String> openChat(String id) =>
      guardRequest(() async => (await _remote.post('${_item(id)}/chat'))['id'] as String);

  // 글의 id는 주소에서 올 수 있다
  String _item(String id) => '/${Uri.encodeComponent(id)}';
}
