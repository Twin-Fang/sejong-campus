import '../../../core/format.dart';
import '../../community/presentation/community_labels.dart';
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/market_item.dart';

const _countWords = ['한', '두', '세', '네', '다섯', '여섯', '일곱', '여덟', '아홉', '열'];

/// 주소에 적힌 종류("USED_GOODS"). 없거나 틀리면 null이다.
MarketType? marketTypeOf(String? code) => MarketType.values.where((type) => type.code == code).firstOrNull;

extension MarketTypeLook on MarketType {
  String get icon => switch (this) {
    MarketType.usedGoods => 'M4.5 5.5h7l8 8-6.5 6.5-8.5-8.5ZM8.7 9.7v.1',
    MarketType.groupBuy => 'M4.5 8 12 4l7.5 4v8L12 20l-7.5-4ZM4.5 8l7.5 4 7.5-4M12 12v8',
    MarketType.errand => 'M9 5.5H6.5a1 1 0 0 0-1 1V19a1 1 0 0 0 1 1h11a1 1 0 0 0 1-1V6.5a1 1 0 0 0-1-1H15M9 4h6v3.5H9ZM9 13.5l2.2 2.2 4-4.2',
  };

  /// 종류를 고를 때의 한 줄.
  String get hint => switch (this) {
    MarketType.usedGoods => '쓰던 물건이나 새 제품을 팔아요',
    MarketType.groupBuy => '여럿이 모여 싸게 사고 나눠요',
    MarketType.errand => '사례금을 주고 부탁해요',
  };

  String get placeLabel => switch (this) {
    MarketType.groupBuy => '나눌 곳',
    MarketType.errand => '장소',
    _ => '만날 곳',
  };
}

extension MarketItemLabel on MarketItem {
  String get priceText => price == 0 && type == MarketType.usedGoods ? '나눔' : '${commaText(price)}원';

  /// 금액 앞에 적는 말. 중고거래에는 없다.
  String? get priceNote => switch (type) {
    MarketType.usedGoods => null,
    MarketType.groupBuy => '1명에',
    MarketType.errand => '사례금',
  };

  /// 받고 있는 글의 상태.
  String get openText => switch (type) {
    MarketType.usedGoods => status.label,
    MarketType.groupBuy => '모집 중',
    MarketType.errand => '도와줄 학생을 찾고 있어요',
  };

  /// 지울 때의 안내.
  String get deleteMessage => type == MarketType.usedGoods ? '되돌릴 수 없어요.' : '참여한 기록도 함께 지워요. 되돌릴 수 없어요.';

  /// 받지 않는 글의 띠. 받고 있으면 null이다.
  String? get badgeText => switch (type) {
    MarketType.usedGoods => status == SaleStatus.onSale ? null : status.label,
    _ when !closed => null,
    _ when isSold => type == MarketType.errand ? '끝났어요' : '모집을 마쳤어요',
    _ when isAssigned => '맡을 학생을 정했어요',
    MarketType.groupBuy when seatsLeft <= 0 => '모두 모였어요',
    _ => '마감됐어요',
  };

  String get gatheredText => '$capacity명 중 $participantCount명';
}

/// "한 자리 남았어요".
String seatsLeftText(int left) => switch (left) {
  <= 0 => '자리가 모두 찼어요',
  <= 10 => '${_countWords[left - 1]} 자리 남았어요',
  _ => '$left자리 남았어요',
};

/// 맡기기 전의 안내. [others]는 고르지 않을 지원자 수다.
String assignTip(int others) => [
  '맡기면 1:1 채팅이 열려요.',
  if (others > 0)
    '다른 ${others <= _countWords.length ? '${_countWords[others - 1]} 학생' : '학생 $others명'}에게는 모집을 마쳤다고 알려요.',
].join(' ');

/// 올리거나 지원한 때: "12분 전에 올렸어요", "방금 올렸어요".
String agoWith(DateTime at, String done) {
  final text = ago(at);
  return text == '방금' ? '$text $done' : '$text에 $done';
}

/// 목록의 마감: "오늘 22:00까지", "12월 28일까지".
String untilText(DateTime at) {
  final left = daysLeft(seoulTime(at));
  return left == 0 || left == 1 ? '${whenText(at)}까지' : '${dayText(at)}까지';
}
