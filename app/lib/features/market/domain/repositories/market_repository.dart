import '../entities/market_community.dart';
import '../entities/market_item.dart';

/// 책 장터. 실패하면 AppException을 던진다.
abstract interface class MarketRepository {
  Future<MarketItems> getItems({required String query, required bool onSaleOnly, required int page});

  Future<MarketDetail> getItem(String id);

  /// 새 글의 id를 돌려준다.
  Future<String> create(MarketDraft draft, AuthorDisplay display);

  Future<void> update(String id, MarketDraft draft);

  Future<void> setStatus(String id, SaleStatus status);

  Future<void> delete(String id);

  /// 사진은 고르는 대로 올리고, 글을 올릴 때 id로 붙인다.
  Future<MarketImage> uploadImage(String path, String name);

  Future<MarketSeller> getSeller();

  Future<void> consent();

  Future<List<MarketComment>> getComments(String postId);

  Future<void> addComment(String postId, String content, AuthorDisplay display);

  Future<void> deleteComment(String id);

  Future<void> report(CommunityTarget target, String id, ReportReason reason);

  Future<void> block(CommunityTarget target, String id);
}
