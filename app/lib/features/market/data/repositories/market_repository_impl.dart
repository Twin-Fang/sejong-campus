import '../../../community/data/models/community_models.dart';
import '../../../community/domain/entities/post.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/market_item.dart';
import '../../domain/repositories/market_repository.dart';
import '../datasources/market_remote_data_source.dart';
import '../models/market_models.dart';

// 내 거래는 할 일이 있는 글을 위로 모으느라 한 번에 받는다. 서버가 한 번에 주는 가장 큰 수다
const _mineSize = {'size': 100};

String _typesOf(MarketType? type) => [
  for (final each in type == null ? MarketType.values : [type]) each.code,
].join(',');

class MarketRepositoryImpl implements MarketRepository {
  const MarketRepositoryImpl(this._remote);

  final MarketRemoteDataSource _remote;

  @override
  Future<MarketItems> getItems({
    required MarketType? type,
    required ItemCategory? category,
    required String query,
    required int page,
    required int size,
  }) => guardRequest(
    () async => marketItemsFromJson(
      await _remote.getItems({
        'type': _typesOf(type),
        'category': ?category?.code,
        if (query.isNotEmpty) 'query': query,
        'page': page,
        'size': size,
      }),
    ),
  );

  @override
  Future<List<MarketItem>> getSimilarItems({
    required MarketType? type,
    required ItemCategory? category,
    required String query,
  }) => guardRequest(
    () async => listFromJson(
      await _remote.getSimilar({'type': _typesOf(type), 'category': ?category?.code, 'query': query}),
      marketItemFromJson,
    ),
  );

  @override
  Future<List<MarketItem>> getMine() =>
      guardRequest(() async => marketItemsFromJson(await _remote.getMine(_mineSize)).items);

  @override
  Future<List<MarketItem>> getJoined() =>
      guardRequest(() async => marketItemsFromJson(await _remote.getJoined(_mineSize)).items);

  @override
  Future<MarketDetail> getItem(String id) => guardRequest(() async => marketDetailFromJson(await _remote.getItem(id)));

  @override
  Future<String> create(MarketDraft draft, AuthorDisplay display) =>
      guardRequest(() async => (await _remote.create(marketDraftToJson(draft, display)))['id'] as String);

  @override
  Future<void> update(String id, MarketDraft draft) => guardRequest(() => _remote.update(id, marketDraftToJson(draft)));

  @override
  Future<void> setStatus(String id, SaleStatus status) => guardRequest(() => _remote.setStatus(id, status.code));

  @override
  Future<void> join(String id) => guardRequest(() => _remote.join(id));

  @override
  Future<void> leave(String id) => guardRequest(() => _remote.leave(id));

  @override
  Future<void> select(String id, String participantId) => guardRequest(() => _remote.select(id, participantId));

  @override
  Future<String> openChat(String id) => guardRequest(() async => (await _remote.openChat(id))['id'] as String);

  @override
  Future<void> delete(String id) => guardRequest(() => _remote.delete(id));

  @override
  Future<MarketImage> uploadImage(String path, String name) =>
      guardRequest(() async => marketImageFromJson(await _remote.uploadImage(path, name)));
}
