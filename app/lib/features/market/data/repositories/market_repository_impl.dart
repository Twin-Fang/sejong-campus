import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/market_community.dart';
import '../../domain/entities/market_item.dart';
import '../../domain/repositories/market_repository.dart';
import '../datasources/market_remote_data_source.dart';
import '../models/market_models.dart';

class MarketRepositoryImpl implements MarketRepository {
  const MarketRepositoryImpl(this._remote);

  final MarketRemoteDataSource _remote;

  @override
  Future<MarketItems> getItems({required String query, required bool onSaleOnly, required int page}) =>
      guardRequest(() async => marketItemsFromJson(await _remote.getItems(query, onSaleOnly, page)));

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
  Future<void> delete(String id) => guardRequest(() => _remote.delete(id));

  @override
  Future<MarketImage> uploadImage(String path, String name) =>
      guardRequest(() async => marketImageFromJson(await _remote.uploadImage(path, name)));

  @override
  Future<MarketSeller> getSeller() => guardRequest(() async => marketSellerFromJson(await _remote.getMe()));

  @override
  Future<void> consent() => guardRequest(_remote.consent);

  @override
  Future<List<MarketComment>> getComments(String postId) => guardRequest(
    () async => [
      for (final row in await _remote.getComments(postId)) marketCommentFromJson(row as Map<String, dynamic>),
    ],
  );

  @override
  Future<void> addComment(String postId, String content, AuthorDisplay display) =>
      guardRequest(() => _remote.addComment(postId, content, display.code));

  @override
  Future<void> deleteComment(String id) => guardRequest(() => _remote.deleteComment(id));

  @override
  Future<void> report(CommunityTarget target, String id, ReportReason reason) =>
      guardRequest(() => _remote.report(target.path, id, reason.code));

  @override
  Future<void> block(CommunityTarget target, String id) => guardRequest(() => _remote.block(target.path, id));
}
