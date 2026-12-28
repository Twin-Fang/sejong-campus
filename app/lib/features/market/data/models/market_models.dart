import '../../../auth/domain/entities/avatar.dart';
import '../../../community/domain/entities/post.dart';
import '../../domain/entities/market_item.dart';

/// 서버의 MarketItemSummaryResponse. 관심과 채팅 수를 주지 않는 서버에서는 0과 false다.
MarketItem marketItemFromJson(Map<String, dynamic> json) => MarketItem(
  id: json['id'] as String,
  type: MarketType.values.firstWhere((value) => value.code == json['type']),
  category: ItemCategory.values.where((value) => value.code == json['category']).firstOrNull,
  title: json['title'] as String,
  course: json['course'] as String,
  price: json['price'] as int,
  condition: json['condition'] as String,
  brandNew: json['brandNew'] as bool,
  place: json['place'] as String,
  status: SaleStatus.values.firstWhere((value) => value.code == json['status']),
  author: json['author'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
  imageUrl: json['imageUrl'] as String?,
  linkUrl: json['linkUrl'] as String?,
  capacity: json['capacity'] as int?,
  participantCount: json['participantCount'] as int,
  deadline: switch (json['deadline']) {
    final String at => DateTime.parse(at),
    _ => null,
  },
  closed: json['closed'] as bool,
  joined: json['joined'] as bool,
  selected: json['selected'] as bool,
  likeCount: json['likeCount'] as int? ?? 0,
  liked: json['liked'] as bool? ?? false,
  chatCount: json['chatCount'] as int? ?? 0,
);

/// 서버의 PagedModel.
MarketItems marketItemsFromJson(Map<String, dynamic> json) => MarketItems(
  items: [for (final row in json['content'] as List<dynamic>) marketItemFromJson(row as Map<String, dynamic>)],
  total: (json['page'] as Map<String, dynamic>)['totalElements'] as int,
);

/// 서버의 FileResponse. 장터 사진은 누구나 보는 파일이라 url이 있다.
MarketImage marketImageFromJson(Map<String, dynamic> json) =>
    MarketImage(id: json['id'] as String, url: json['url'] as String);

/// 서버의 MarketParticipantResponse. avatar를 주지 않는 서버에서는 정문이다.
MarketParticipant _participantFromJson(Map<String, dynamic> json) => MarketParticipant(
  id: json['id'] as String,
  name: json['name'] as String,
  selected: json['selected'] as bool,
  joinedAt: DateTime.parse(json['joinedAt'] as String),
  avatar: faceOf(json['avatar'], json['photoUrl']),
);

/// 서버의 MarketItemResponse.
MarketDetail marketDetailFromJson(Map<String, dynamic> json) => MarketDetail(
  item: marketItemFromJson(json['item'] as Map<String, dynamic>),
  content: json['content'] as String,
  mine: json['mine'] as bool,
  images: [for (final row in json['images'] as List<dynamic>) marketImageFromJson(row as Map<String, dynamic>)],
  participants: [
    for (final row in json['participants'] as List<dynamic>) _participantFromJson(row as Map<String, dynamic>),
  ],
  // 주지 않는 서버에서는 정문이다
  authorAvatar: faceOf(json['authorAvatar'], json['authorPhotoUrl']),
);

/// 서버의 MarketItemRequest. [display]는 올릴 때만 보낸다.
Map<String, Object?> marketDraftToJson(MarketDraft draft, [AuthorDisplay? display]) => {
  'type': draft.type.code,
  'category': draft.category?.code,
  'title': draft.title,
  'course': draft.course,
  'price': draft.price,
  'condition': draft.condition,
  'brandNew': draft.brandNew,
  'place': draft.place,
  'content': draft.content,
  'linkUrl': draft.linkUrl,
  'capacity': draft.capacity,
  'deadline': draft.deadline?.toUtc().toIso8601String(),
  'imageIds': draft.imageIds,
  'authorDisplay': ?display?.name.toUpperCase(),
};
