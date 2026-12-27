import '../../../community/domain/entities/post.dart';
import '../entities/market_item.dart';

/// 장터. 글의 신고와 차단, 이용 동의는 커뮤니티 것을 쓴다. 실패하면 AppException을 던진다.
abstract interface class MarketRepository {
  /// 마감된 글은 빼고 새로 올라온 순서로 받는다. [type]이 null이면 모든 종류다.
  Future<MarketItems> getItems({
    required MarketType? type,
    required ItemCategory? category,
    required String query,
    required int page,
    required int size,
  });

  /// 글자로는 맞지 않지만 뜻이 비슷한 글. 가까운 순서로 10개까지이고, AI가 답하지 못하면 비어 있다. [type]이 null이면 모든 종류다.
  Future<List<MarketItem>> getSimilarItems({
    required MarketType? type,
    required ItemCategory? category,
    required String query,
  });

  // 내 거래는 칩에 수를 적고 할 일이 있는 글을 위로 모으느라 모두 받는다
  Future<List<MarketItem>> getMine();

  Future<List<MarketItem>> getJoined();

  /// 관심을 누른 글.
  Future<List<MarketItem>> getLiked();

  /// 이 글과 비슷한 글. 가까운 순서로 6개까지다.
  Future<List<MarketItem>> getItemsLike(String id);

  Future<MarketDetail> getItem(String id);

  /// 새 글의 id를 돌려준다.
  Future<String> create(MarketDraft draft, AuthorDisplay display);

  Future<void> update(String id, MarketDraft draft);

  Future<void> setStatus(String id, SaleStatus status);

  /// 공동구매에 참여하거나 심부름에 지원한다.
  Future<void> join(String id);

  Future<void> leave(String id);

  Future<void> select(String id, String participantId);

  Future<void> delete(String id);

  /// 이 글로 대화할 방을 열고 그 id를 돌려준다.
  Future<String> openChat(String id);

  /// 사진은 고르는 대로 올리고, 글을 올릴 때 id로 붙인다.
  Future<MarketImage> uploadImage(String path, String name);
}
