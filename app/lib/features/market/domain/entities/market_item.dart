import '../../../auth/domain/entities/avatar.dart';

/// 서버의 MarketType. [code]는 서버 값, [label]은 화면 글이다.
enum MarketType {
  usedGoods('USED_GOODS', '중고거래'),
  groupBuy('GROUP_BUY', '공동구매'),
  errand('ERRAND', '심부름');

  const MarketType(this.code, this.label);

  final String code;
  final String label;
}

/// 서버의 ItemCategory. 중고거래에만 있다.
enum ItemCategory {
  book('BOOK', '책'),
  electronics('ELECTRONICS', '전자기기'),
  living('LIVING', '생활용품'),
  fashion('FASHION', '옷'),
  hobby('HOBBY', '취미'),
  other('OTHER', '그 밖에');

  const ItemCategory(this.code, this.label);

  final String code;
  final String label;
}

/// 서버의 SaleStatus. 예약 중은 중고거래에만 있다.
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
    required this.type,
    required this.title,
    required this.course,
    required this.price,
    required this.condition,
    required this.brandNew,
    required this.place,
    required this.status,
    required this.author,
    required this.createdAt,
    required this.participantCount,
    required this.closed,
    required this.joined,
    required this.selected,
    this.category,
    this.imageUrl,
    this.linkUrl,
    this.capacity,
    this.deadline,
    this.likeCount = 0,
    this.liked = false,
    this.chatCount = 0,
  });

  final String id;
  final MarketType type;
  final ItemCategory? category;
  final String title;

  /// 책의 과목. 안 적었으면 빈 글이다.
  final String course;

  /// 가격, 1명이 낼 돈, 사례금.
  final int price;

  /// 서버의 BookCondition 값. 먼저 설치한 앱만 보여 주므로 고칠 때 받은 값을 그대로 돌려보낸다.
  final String condition;
  final bool brandNew;

  /// 만날 곳, 나눌 곳.
  final String place;
  final SaleStatus status;

  /// 서버가 이름을 가려서 보낸 글쓴이.
  final String author;
  final DateTime createdAt;
  final String? imageUrl;
  final String? linkUrl;

  /// 글쓴이까지 센 인원. 공동구매에만 있다.
  final int? capacity;

  /// 인원을 정하는 종류면 글쓴이까지 모인 수, 심부름이면 지원한 학생 수.
  final int participantCount;

  /// 공동구매의 마감, 심부름을 끝낼 시각.
  final DateTime? deadline;

  /// 거래가 끝났거나 인원이 찼거나 시간이 지났거나 심부름을 맡은 학생이 있다.
  final bool closed;

  /// 내가 참여하거나 지원했다.
  final bool joined;

  /// 내가 심부름을 맡았다.
  final bool selected;

  /// 관심을 누른 학생 수와, 내가 눌렀는지.
  final int likeCount;
  final bool liked;

  /// 학생이 한 번이라도 말한 채팅방의 수.
  final int chatCount;

  bool get isSold => status == SaleStatus.sold;
  bool get isPast => deadline?.isBefore(DateTime.now()) ?? false;

  /// 거래를 마쳤거나 시간이 지나 더 할 일이 없다.
  bool get isOver => isSold || isPast;
  int get seatsLeft => capacity == null ? 0 : capacity! - participantCount;

  /// 심부름을 맡은 학생이 있다. 누구인지는 글쓴이의 상세에만 온다.
  bool get isAssigned => type == MarketType.errand && closed && !isOver;

  /// 참여나 지원이 살아 있어 취소할 수 있다.
  bool get canLeave => joined && !isPast && !isSold && (selected || !isAssigned);
}

/// 참여하거나 지원한 학생. [id]는 회원 번호가 아니다.
class MarketParticipant {
  const MarketParticipant({
    required this.id,
    required this.name,
    required this.selected,
    required this.joinedAt,
    required this.avatar,
  });

  final String id;
  final String name;
  final bool selected;
  final DateTime joinedAt;
  final ProfileFace avatar;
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
  const MarketDetail({
    required this.item,
    required this.content,
    required this.mine,
    required this.images,
    required this.participants,
    required this.authorAvatar,
  });

  final MarketItem item;
  final String content;
  final bool mine;
  final List<MarketImage> images;

  /// 글쓴이가 볼 때만 들어 있다.
  final List<MarketParticipant> participants;
  final ProfileFace authorAvatar;
}

/// 올리거나 고칠 내용. 종류에 없는 값은 비워 두면 서버가 버린다.
class MarketDraft {
  const MarketDraft({
    required this.type,
    required this.title,
    required this.price,
    required this.place,
    required this.content,
    required this.imageIds,
    required this.condition,
    required this.brandNew,
    required this.course,
    this.category,
    this.linkUrl,
    this.capacity,
    this.deadline,
  });

  final MarketType type;
  final String title;
  final int price;
  final String place;
  final String content;
  final List<String> imageIds;
  final String condition;
  final bool brandNew;
  final String course;
  final ItemCategory? category;
  final String? linkUrl;
  final int? capacity;
  final DateTime? deadline;
}
