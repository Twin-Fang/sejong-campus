import '../../domain/entities/place.dart';
import '../../domain/entities/shop.dart';

/// 서버의 값: lateNight → LATE_NIGHT
String codeOf(Enum value) => value.name.replaceAllMapped(RegExp('[A-Z]'), (match) => '_${match[0]}').toUpperCase();

T _enumOf<T extends Enum>(List<T> values, Object? code) => values.firstWhere((value) => codeOf(value) == code);

Iterable<Map<String, dynamic>> _rows(Object? list) => (list as List).cast<Map<String, dynamic>>();

List<T> listFromJson<T>(Object? list, T Function(Map<String, dynamic>) read) => [
  for (final row in _rows(list)) read(row),
];

/// 서버의 PagedModel.
ShopPage<T> pageFromJson<T>(Map<String, dynamic> json, T Function(Map<String, dynamic>) read) {
  final page = json['page'] as Map<String, dynamic>, next = (page['number'] as int) + 1;
  return (
    items: listFromJson(json['content'], read),
    total: page['totalElements'] as int,
    nextPage: next,
    hasNext: next < (page['totalPages'] as int),
  );
}

Place _placeFromJson(Map<String, dynamic> json) => (
  placeId: json['placeId'] as String,
  name: json['name'] as String,
  address: json['address'] as String,
  latitude: (json['latitude'] as num).toDouble(),
  longitude: (json['longitude'] as num).toDouble(),
);

PlacePage placePageFromJson(Map<String, dynamic> json) =>
    (places: listFromJson(json['places'], _placeFromJson), hasNext: json['hasNext'] as bool);

LiveShop liveShopFromJson(Map<String, dynamic> json) => (
  shopId: json['shopId'] as String,
  state: _enumOf(LiveState.values, json['state']),
  place: switch (json['place']) {
    final Map<String, dynamic> place => _placeFromJson(place),
    _ => null,
  },
);

ShopArea areaFromJson(Map<String, dynamic> json) => (id: json['id'] as String, name: json['name'] as String);

Shop shopFromJson(Map<String, dynamic> json) => Shop(
  id: json['id'] as String,
  placeId: json['placeId'] as String,
  placeUrl: json['placeUrl'] as String,
  query: json['query'] as String,
  kind: _enumOf(ShopKind.values, json['kind']),
  areaId: json['areaId'] as String?,
  area: json['area'] as String?,
  isAd: json['ad'] as bool,
  isListed: json['listed'] as bool,
  againCount: json['againCount'] as int,
  deal: json['deal'] as String?,
);

ShopPhoto _photoFromJson(Map<String, dynamic> json) => (id: json['id'] as String, url: json['url'] as String);

ShopDeal dealFromJson(Map<String, dynamic> json) {
  final account = json['account'] as Map<String, dynamic>, manage = json['manage'] as Map<String, dynamic>?;
  return ShopDeal(
    id: json['id'] as String,
    name: json['name'] as String,
    shop: switch (json['shop']) {
      final Map<String, dynamic> shop => shopFromJson(shop),
      _ => null,
    },
    benefit: json['benefit'] as String,
    terms: json['terms'] as String,
    endsOn: DateTime.tryParse(json['endsOn'] as String? ?? ''),
    isEnded: json['ended'] as bool,
    photo: switch (json['photo']) {
      final Map<String, dynamic> photo => _photoFromJson(photo),
      _ => null,
    },
    account: (id: account['id'] as String, name: account['name'] as String, logoUrl: account['logoUrl'] as String?),
    hiddenReason: manage?['hiddenReason'] as String?,
    uploader: (manage?['uploader'] as Map<String, dynamic>?)?['name'] as String?,
  );
}

ShopDetail shopDetailFromJson(Map<String, dynamic> json) => (
  shop: shopFromJson(json['shop'] as Map<String, dynamic>),
  isAgain: json['again'] as bool,
  isSaved: json['saved'] as bool,
  menus: (json['menus'] as List).cast<String>(),
  deals: listFromJson(json['deals'], dealFromJson),
  requestId: json['requestId'] as String?,
);

ShopReview reviewFromJson(Map<String, dynamic> json) => ShopReview(
  id: json['id'] as String,
  author: json['author'] as String,
  isAnonymous: json['anonymous'] as bool,
  isMine: json['mine'] as bool,
  content: json['content'] as String,
  menu: json['menu'] as String,
  moods: [for (final mood in json['moods'] as List) _enumOf(ShopMood.values, mood)],
  photos: listFromJson(json['photos'], _photoFromJson),
  createdAt: DateTime.parse(json['createdAt'] as String),
  hiddenReason: json['hiddenReason'] as String?,
  isRequested: json['requested'] as bool,
);

ShopRequest requestFromJson(Map<String, dynamic> json) => ShopRequest(
  id: json['id'] as String,
  shop: shopFromJson(json['shop'] as Map<String, dynamic>),
  review: switch (json['review']) {
    final Map<String, dynamic> review => reviewFromJson(review),
    _ => null,
  },
  votes: json['votes'] as int,
  required: json['required'] as int,
  isVoted: json['voted'] as bool,
  isMine: json['mine'] as bool,
  state: _enumOf(ShopRequestState.values, json['state']),
  closedReason: json['closedReason'] as String?,
  expiresAt: DateTime.parse(json['expiresAt'] as String),
);

KnownShop knownShopFromJson(Map<String, dynamic> json) => (
  placeId: json['placeId'] as String,
  shopId: json['shopId'] as String?,
  isListed: json['listed'] as bool,
  requestId: json['requestId'] as String?,
  kind: _enumOf(ShopKind.values, json['kind']),
  areaId: json['areaId'] as String?,
);

/// 서버의 PlaceRequest. 카카오가 준 이름, 주소, 좌표는 보내지 않는다.
Map<String, Object?> placeToJson(PickedShop place) => {
  'placeId': place.key.placeId,
  'query': place.key.query,
  'kind': codeOf(place.kind!),
  'areaId': place.areaId,
};

Map<String, Object?> reviewToJson(ShopReviewDraft review, {String? shopId}) => {
  'shopId': shopId,
  'content': review.content,
  'menu': review.menu,
  'moods': [for (final mood in review.moods) codeOf(mood)],
  'photoIds': review.photoIds,
  'authorDisplay': codeOf(review.display),
};

Map<String, Object?> dealToJson(ShopDealDraft deal) => {
  'place': switch (deal.place) {
    final place? => {...placeToJson(place), 'areaId': deal.areaId},
    null => null,
  },
  'name': deal.name,
  'areaId': deal.areaId,
  'benefit': deal.benefit,
  'terms': deal.terms,
  'endsOn': deal.endsOn,
  'photoId': deal.photoId,
};
