import 'dart:typed_data';

import '../../../community/domain/entities/moderation.dart' show ReportReason;
import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/shop.dart';
import '../../domain/repositories/shop_repository.dart';
import '../datasources/shop_remote_data_source.dart';
import '../models/shop_models.dart';

const _shops = '/api/shops';
const _requests = '/api/shop-requests';
const _reviews = '/api/shop-reviews';

class ShopRepositoryImpl implements ShopRepository {
  const ShopRepositoryImpl(this._remote);

  final ShopRemoteDataSource _remote;

  @override
  Future<PlacePage> searchPlaces(String query, int page) => guardRequest(
    () async => placePageFromJson(await _remote.get('$_shops/live/search', {'query': query, 'page': page})),
  );

  @override
  Future<List<LiveShop>> findLive(List<String> shopIds) => guardRequest(
    () async => listFromJson(await _remote.getList('$_shops/live', {'ids': shopIds.join(',')}), liveShopFromJson),
  );

  @override
  Future<List<ShopArea>> getAreas() =>
      guardRequest(() async => listFromJson(await _remote.getList('$_shops/areas'), areaFromJson));

  @override
  Future<ShopPage<Shop>> getShops(ShopFilter filter, int page) =>
      guardRequest(() async => pageFromJson(await _remote.get(_shops, _query(filter, page)), shopFromJson));

  @override
  Future<ShopPage<Shop>> getSaved(int page) =>
      guardRequest(() async => pageFromJson(await _remote.get('$_shops/saved', {'page': page}), shopFromJson));

  @override
  Future<List<ShopDeal>> getDeals() =>
      guardRequest(() async => listFromJson(await _remote.getList('$_shops/deals'), dealFromJson));

  @override
  Future<ShopDetail> getShop(String id) =>
      guardRequest(() async => shopDetailFromJson(await _remote.get(_path(_shops, id))));

  @override
  Future<List<KnownShop>> getKnown(List<String> placeIds) => guardRequest(
    () async => listFromJson(await _remote.getList('$_shops/places', {'ids': placeIds.join(',')}), knownShopFromJson),
  );

  @override
  Future<void> setAgain(String id, {required bool on}) => _mark('${_path(_shops, id)}/again', on);

  @override
  Future<void> setSaved(String id, {required bool on}) => _mark('${_path(_shops, id)}/save', on);

  Future<void> _mark(String path, bool on) => guardRequest(() => on ? _remote.put(path) : _remote.delete(path));

  @override
  Future<void> report(String id, ShopReportReason reason, String detail) =>
      guardRequest(() => _remote.put('${_path(_shops, id)}/report', {'reason': codeOf(reason), 'detail': detail}));

  @override
  Future<ShopPage<ShopRequest>> getRequests(ShopFilter filter, int page) =>
      guardRequest(() async => pageFromJson(await _remote.get(_requests, _query(filter, page)), requestFromJson));

  @override
  Future<List<ShopRequest>> getMyEndedRequests() =>
      guardRequest(() async => listFromJson(await _remote.getList('$_requests/ended'), requestFromJson));

  @override
  Future<ShopRequest> getRequest(String id) =>
      guardRequest(() async => requestFromJson(await _remote.get(_path(_requests, id))));

  @override
  Future<String> createRequest(PickedShop place, ShopReviewDraft review) => guardRequest(
    () async =>
        (await _remote.post(_requests, {'place': placeToJson(place), 'review': reviewToJson(review)}))['id'] as String,
  );

  @override
  Future<ShopRequest> vote(String id) =>
      guardRequest(() async => requestFromJson(await _remote.post('${_path(_requests, id)}/votes')));

  @override
  Future<ShopPage<ShopReview>> getReviews(String shopId, int page) => guardRequest(
    () async => pageFromJson(await _remote.get(_reviews, {'shopId': shopId, 'page': page}), reviewFromJson),
  );

  @override
  Future<void> createReview(String shopId, ShopReviewDraft review) =>
      guardRequest(() => _remote.send(_reviews, reviewToJson(review, shopId: shopId)));

  @override
  Future<void> updateReview(String id, ShopReviewDraft review) =>
      guardRequest(() => _remote.put('$_reviews/$id', reviewToJson(review)));

  @override
  Future<void> deleteReview(String id) => guardRequest(() => _remote.delete('$_reviews/$id'));

  @override
  Future<void> reportReview(String id, ReportReason reason) =>
      guardRequest(() => _remote.put('$_reviews/$id/report', {'reason': reason.code}));

  @override
  Future<void> blockReviewer(String id) => guardRequest(() => _remote.put('$_reviews/$id/block'));

  @override
  Future<ShopPhoto> uploadReviewPhoto(Uint8List bytes) => _upload('SHOP_REVIEW_IMAGE', bytes);

  @override
  Future<ShopPhoto> uploadDealPhoto(Uint8List bytes) => _upload('SHOP_DEAL_IMAGE', bytes);

  Future<ShopPhoto> _upload(String purpose, Uint8List bytes) => guardRequest(() async {
    final id = (await _remote.upload(purpose, bytes))['id'] as String;
    return (id: id, url: '/api/files/$id/content');
  });

  @override
  Future<List<ShopDeal>> getAccountDeals(String accountId) =>
      guardRequest(() async => listFromJson(await _remote.getList(_deals(accountId)), dealFromJson));

  @override
  Future<void> createDeals(String accountId, List<ShopDealDraft> deals) => guardRequest(
    () => _remote.send(_deals(accountId), {
      'deals': [for (final deal in deals) dealToJson(deal)],
    }),
  );

  @override
  Future<void> updateDeal(String accountId, String id, ShopDealDraft deal) =>
      guardRequest(() => _remote.put('${_deals(accountId)}/$id', dealToJson(deal)));

  @override
  Future<void> endDeal(String accountId, String id) => guardRequest(() => _remote.send('${_deals(accountId)}/$id/end'));

  @override
  Future<void> deleteDeal(String accountId, String id) =>
      guardRequest(() => _remote.delete('${_deals(accountId)}/$id'));

  Map<String, Object?> _query(ShopFilter filter, int page) => {
    'page': page,
    'areaId': ?filter.areaId,
    if (filter.kind case final kind?) 'kind': codeOf(kind),
    if (filter.query.isNotEmpty) 'query': filter.query,
    if (filter.placeIds.isNotEmpty) 'placeIds': filter.placeIds.join(','),
  };

  String _deals(String accountId) => '${_path('/api/official-accounts', accountId)}/deals';

  // 번호는 주소와 알림에서 올 수 있다
  String _path(String root, String id) => '$root/${Uri.encodeComponent(id)}';
}
