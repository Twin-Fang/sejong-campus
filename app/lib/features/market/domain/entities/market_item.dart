/// 서버의 BookCondition. [code]는 서버 값, [label]은 화면 글이다.
enum BookCondition {
  likeNew('LIKE_NEW', '새 책 같아요'),
  good('GOOD', '깨끗해요'),
  used('USED', '필기가 있어요');

  const BookCondition(this.code, this.label);

  final String code;
  final String label;
}

/// 서버의 SaleStatus.
enum SaleStatus {
  onSale('ON_SALE', '판매 중'),
  reserved('RESERVED', '예약 중'),
  sold('SOLD', '거래 완료');

  const SaleStatus(this.code, this.label);

  final String code;
  final String label;
}

class MarketItem {
  const MarketItem({
    required this.id,
    required this.title,
    required this.course,
    required this.price,
    required this.condition,
    required this.place,
    required this.status,
    required this.author,
    required this.commentCount,
    required this.createdAt,
    this.imageUrl,
  });

  final String id;
  final String title;

  /// 안 적었으면 빈 글이다.
  final String course;
  final int price;
  final BookCondition condition;
  final String place;
  final SaleStatus status;

  /// 서버가 이름을 가려서 보낸 판매자.
  final String author;
  final int commentCount;
  final DateTime createdAt;
  final String? imageUrl;
}

/// 올린 사진.
class MarketImage {
  const MarketImage({required this.id, required this.url});

  final String id;
  final String url;
}

/// 한 번에 받은 목록. [total]은 서버에 있는 전체 수다.
class MarketItems {
  const MarketItems({required this.items, required this.total});

  final List<MarketItem> items;
  final int total;
}

class MarketDetail {
  const MarketDetail({required this.item, required this.content, required this.mine, required this.images});

  final MarketItem item;
  final String content;
  final bool mine;
  final List<MarketImage> images;
}

/// 올리거나 고칠 내용.
class MarketDraft {
  const MarketDraft({
    required this.title,
    required this.course,
    required this.price,
    required this.condition,
    required this.place,
    required this.content,
    required this.imageIds,
  });

  final String title;
  final String course;
  final int price;
  final BookCondition condition;
  final String place;
  final String content;
  final List<String> imageIds;
}
