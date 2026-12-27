import 'dart:typed_data';

import '../../../community/domain/entities/moderation.dart' show ReportReason;
import '../entities/place.dart';
import '../entities/shop.dart';

/// 학교 주변의 가게와 제휴. 실패하면 AppException을 던진다.
abstract interface class ShopRepository {
  /// 카카오맵에서 가게를 찾는다. 한 쪽에 15곳이고 [page]는 1부터 3까지다.
  Future<PlacePage> searchPlaces(String query, int page);

  /// 저장한 가게(20곳까지)를 카카오맵에서 다시 찾는다. 숨긴 가게는 빠진다.
  Future<List<LiveShop>> findLive(List<String> shopIds);

  Future<List<ShopArea>> getAreas();

  Future<ShopPage<Shop>> getShops(ShopFilter filter, int page);

  Future<ShopPage<Shop>> getSaved(int page);

  /// 지금 하는 제휴와 끝난 제휴 모두.
  Future<List<ShopDeal>> getDeals();

  Future<ShopDetail> getShop(String id);

  /// 찾은 장소(45곳까지) 가운데 이미 있는 것만 준다.
  Future<List<KnownShop>> getKnown(List<String> placeIds);

  Future<void> setAgain(String id, {required bool on});

  Future<void> setSaved(String id, {required bool on});

  Future<void> report(String id, ShopReportReason reason, String detail);

  Future<ShopPage<ShopRequest>> getRequests(ShopFilter filter, int page);

  /// 7일 안에 요청했지만 등록하지 못한 내 요청.
  Future<List<ShopRequest>> getMyEndedRequests();

  Future<ShopRequest> getRequest(String id);

  /// 새 요청의 id를 돌려준다. 그 가게에 이미 쓴 한 줄이 있으면 고쳐 쓴다.
  Future<String> createRequest(PickedShop place, ShopReviewDraft review);

  /// 추천한다. 바뀐 요청을 돌려준다.
  Future<ShopRequest> vote(String id);

  Future<ShopPage<ShopReview>> getReviews(String shopId, int page);

  Future<void> createReview(String shopId, ShopReviewDraft review);

  /// 이름 표시는 바꿀 수 없다.
  Future<void> updateReview(String id, ShopReviewDraft review);

  Future<void> deleteReview(String id);

  Future<void> reportReview(String id, ReportReason reason);

  Future<void> blockReviewer(String id);

  Future<ShopPhoto> uploadReviewPhoto(Uint8List bytes);

  Future<ShopPhoto> uploadDealPhoto(Uint8List bytes);

  Future<List<ShopDeal>> getAccountDeals(String accountId);

  Future<void> createDeals(String accountId, List<ShopDealDraft> deals);

  /// 고친다. 끝난 제휴면 다시 시작한다.
  Future<void> updateDeal(String accountId, String id, ShopDealDraft deal);

  Future<void> endDeal(String accountId, String id);

  Future<void> deleteDeal(String accountId, String id);
}
