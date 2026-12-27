import '../../../community/domain/entities/post.dart' show AuthorDisplay;
import 'place.dart';

enum ShopKind { meal, cafe, bar, etc }

enum ShopMood { alone, group, lateNight, study }

enum ShopReportReason { wrongInfo, closed, dealChanged, other }

typedef ShopArea = ({String id, String name});

/// 가게 하나. 이름, 주소, 위치는 저장하지 않아 볼 때마다 [query]로 카카오맵에서 다시 찾는다.
class Shop {
  const Shop({
    required this.id,
    required this.placeId,
    required this.placeUrl,
    required this.query,
    required this.kind,
    required this.areaId,
    required this.area,
    required this.isAd,
    required this.isListed,
    required this.againCount,
    required this.deal,
  });

  final String id;
  final String placeId;
  final String placeUrl;

  /// 가게를 고를 때 검색창에 직접 친 말.
  final String query;
  final ShopKind kind;
  final String? areaId;
  final String? area;
  final bool isAd;

  /// 추천 맛집인지. 아니면 제휴만 하는 매장이거나 추천받는 중이다.
  final bool isListed;
  final int againCount;

  /// 지금 하는 제휴의 내용.
  final String? deal;
}

/// 우리 API가 준 사진. [url]은 로그인한 채로 받는 주소다.
typedef ShopPhoto = ({String id, String url});

/// 단체가 맺은 제휴. [name]은 매장이면 고를 때 친 말, 아니면 적은 이름이다. 학교 주변 매장이 아니면 [shop]이 null이다.
class ShopDeal {
  const ShopDeal({
    required this.id,
    required this.name,
    required this.shop,
    required this.benefit,
    required this.terms,
    required this.endsOn,
    required this.isEnded,
    required this.photo,
    required this.account,
    required this.hiddenReason,
    required this.uploader,
  });

  final String id;
  final String name;
  final Shop? shop;
  final String benefit;
  final String terms;

  /// 끝나는 날. 정하지 않았으면 null이다.
  final DateTime? endsOn;
  final bool isEnded;
  final ShopPhoto? photo;
  final ({String id, String name, String? logoUrl}) account;

  /// 관리자가 숨긴 까닭. 그 단체를 맡은 학생에게만 온다.
  final String? hiddenReason;

  /// 올린 학생. 그 단체를 맡은 학생에게만 오고, 관리자가 올렸거나 탈퇴했으면 null이다.
  final String? uploader;
}

typedef ShopDetail = ({
  Shop shop,
  bool isAgain,
  bool isSaved,
  List<String> menus,
  List<ShopDeal> deals,

  /// 추천받는 중인 요청.
  String? requestId,
});

/// 한 줄 평. [author]는 고른 대로 가린 이름이다.
class ShopReview {
  const ShopReview({
    required this.id,
    required this.author,
    required this.isAnonymous,
    required this.isMine,
    required this.content,
    required this.menu,
    required this.moods,
    required this.photos,
    required this.createdAt,
    required this.hiddenReason,
    required this.isRequested,
  });

  final String id;
  final String author;
  final bool isAnonymous;
  final bool isMine;
  final String content;
  final String menu;
  final List<ShopMood> moods;
  final List<ShopPhoto> photos;
  final DateTime createdAt;

  /// 내 글을 관리자가 숨겼을 때만 있다.
  final String? hiddenReason;

  /// 추천받는 중인 요청에 쓴 글. 고칠 수 없고, 지우면 요청도 그만둔다.
  final bool isRequested;
}

/// [open]은 추천받는 중, [listed]는 등록한 것, [ended]는 24시간이 지난 것, [closed]는 그만두거나 관리자가 내린 것이다.
enum ShopRequestState { open, listed, ended, closed }

/// 추천 맛집으로 등록해 달라는 요청.
class ShopRequest {
  const ShopRequest({
    required this.id,
    required this.shop,
    required this.review,
    required this.votes,
    required this.required,
    required this.isVoted,
    required this.isMine,
    required this.state,
    required this.closedReason,
    required this.expiresAt,
  });

  final String id;
  final Shop shop;
  final ShopReview? review;
  final int votes;
  final int required;
  final bool isVoted;
  final bool isMine;
  final ShopRequestState state;

  /// 내 요청을 관리자가 내렸을 때만 있다.
  final String? closedReason;
  final DateTime expiresAt;
}

/// 찾은 장소 가운데 이미 있는 것. [shopId]가 있으면 볼 수 있는 가게, [requestId]가 있으면 추천받는 중이다.
typedef KnownShop = ({String placeId, String? shopId, bool isListed, String? requestId, ShopKind kind, String? areaId});

/// 한 번에 받은 목록. [total]은 서버에 있는 전체 수다.
typedef ShopPage<T> = ({List<T> items, int total, int nextPage, bool hasNext});

/// 목록을 거르는 조건. 이름으로 찾을 때는 친 말([query])과 같은 말로 카카오맵에서 찾은 장소([placeIds])를 함께 준다.
typedef ShopFilter = ({String? areaId, ShopKind? kind, String query, List<String> placeIds});

/// 적는 화면에서 고른 가게. 카카오가 준 이름은 들고 다니지 않는다. [isFixed]면 이미 있는 가게라 종류를 바꾸지 않는다.
typedef PickedShop = ({PlaceKey key, ShopKind? kind, String? areaId, bool isFixed});

typedef ShopReviewDraft = ({
  String content,
  String menu,
  List<ShopMood> moods,
  List<String> photoIds,
  AuthorDisplay display,
});

/// 올리거나 고칠 제휴. [place]와 [name] 가운데 하나만 있다.
typedef ShopDealDraft = ({
  PickedShop? place,
  String? name,
  String? areaId,
  String benefit,
  String terms,
  String? endsOn,
  String? photoId,
});
