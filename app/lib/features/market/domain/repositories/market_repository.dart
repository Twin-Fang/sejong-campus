import '../../../community/domain/entities/post.dart';
import '../entities/market_item.dart';

/// 장터. 글의 신고와 차단, 이용 동의는 커뮤니티 것을 쓴다. 실패하면 AppException을 던진다.
abstract interface class MarketRepository {
  /// 마감된 글은 빼고 새로 올라온 순서로 받는다.
  Future<MarketItems> getItems({
    required MarketType type,
    required ItemCategory? category,
    required String query,
    required int page,
    required int size,
  });

  Future<List<MarketItem>> getMine();

  Future<List<MarketItem>> getJoined();

  Future<MarketDetail> getItem(String id);

  /// 새 글의 id를 돌려준다.
  Future<String> create(MarketDraft draft, AuthorDisplay display);

  Future<void> update(String id, MarketDraft draft);

  Future<void> setStatus(String id, SaleStatus status);

  /// 공동구매와 같이 먹기에 참여하거나 심부름에 지원한다.
  Future<void> join(String id);

  Future<void> leave(String id);

  Future<void> select(String id, String participantId);

  Future<void> delete(String id);

  /// 이 글로 대화할 방을 열고 그 id를 돌려준다.
  Future<String> openChat(String id);

  /// 사진은 고르는 대로 올리고, 글을 올릴 때 id로 붙인다.
  Future<MarketImage> uploadImage(String path, String name);
}
