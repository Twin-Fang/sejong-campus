import '../../domain/entities/market_community.dart';
import '../../domain/entities/market_item.dart';

/// 서버의 MarketItemSummaryResponse.
MarketItem marketItemFromJson(Map<String, dynamic> json) => MarketItem(
  id: json['id'] as String,
  title: json['title'] as String,
  course: json['course'] as String,
  price: json['price'] as int,
  condition: BookCondition.values.firstWhere((value) => value.code == json['condition']),
  place: json['place'] as String,
  status: SaleStatus.values.firstWhere((value) => value.code == json['status']),
  author: json['author'] as String,
  commentCount: json['commentCount'] as int,
  createdAt: DateTime.parse(json['createdAt'] as String),
  imageUrl: json['imageUrl'] as String?,
);

/// 서버의 PagedModel.
MarketItems marketItemsFromJson(Map<String, dynamic> json) => MarketItems(
  items: [for (final row in json['content'] as List<dynamic>) marketItemFromJson(row as Map<String, dynamic>)],
  total: (json['page'] as Map<String, dynamic>)['totalElements'] as int,
);

/// 서버의 FileResponse. 장터 사진은 누구나 보는 파일이라 url이 있다.
MarketImage marketImageFromJson(Map<String, dynamic> json) =>
    MarketImage(id: json['id'] as String, url: json['url'] as String);

/// 서버의 MarketItemResponse.
MarketDetail marketDetailFromJson(Map<String, dynamic> json) => MarketDetail(
  item: marketItemFromJson(json['item'] as Map<String, dynamic>),
  content: json['content'] as String,
  mine: json['mine'] as bool,
  images: [for (final row in json['images'] as List<dynamic>) marketImageFromJson(row as Map<String, dynamic>)],
);

/// 서버의 MarketItemRequest. [display]는 올릴 때만 보낸다.
Map<String, Object?> marketDraftToJson(MarketDraft draft, [AuthorDisplay? display]) => {
  'title': draft.title,
  'course': draft.course,
  'price': draft.price,
  'condition': draft.condition.code,
  'place': draft.place,
  'content': draft.content,
  'imageIds': draft.imageIds,
  'authorDisplay': ?display?.code,
};

/// 서버의 CommentResponse.
MarketComment marketCommentFromJson(Map<String, dynamic> json) => MarketComment(
  id: json['id'] as String,
  author: json['author'] as String? ?? '',
  postAuthor: json['postAuthor'] as bool,
  content: json['content'] as String? ?? '',
  deleted: json['deleted'] as bool,
  mine: json['mine'] as bool,
  createdAt: DateTime.parse(json['createdAt'] as String),
  replies: [for (final row in json['replies'] as List<dynamic>) marketCommentFromJson(row as Map<String, dynamic>)],
);

/// 서버의 MemberResponse 가운데 장터가 쓰는 것.
MarketSeller marketSellerFromJson(Map<String, dynamic> json) => MarketSeller(
  name: json['name'] as String,
  admissionYear: json['admissionYear'] as String,
  major: json['major'] as String?,
  consented: json['communityConsented'] as bool,
);
