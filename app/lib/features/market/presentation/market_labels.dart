import '../../../core/format.dart';
import '../../community/presentation/community_labels.dart';
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/market_item.dart';

const _seatWords = ['한', '두', '세', '네', '다섯', '여섯', '일곱', '여덟', '아홉', '열'];

extension MarketTypeLook on MarketType {
  String get icon => switch (this) {
    MarketType.usedGoods => 'M4.5 5.5h7l8 8-6.5 6.5-8.5-8.5ZM8.7 9.7v.1',
    MarketType.groupBuy => 'M4.5 8 12 4l7.5 4v8L12 20l-7.5-4ZM4.5 8l7.5 4 7.5-4M12 12v8',
    MarketType.meal => 'M7 4v16M4 4v4a3 3 0 0 0 6 0V4M17 20v-6M17 14V4c-2 1-3 3.2-3 6v4Z',
    MarketType.errand => 'M9 5.5H6.5a1 1 0 0 0-1 1V19a1 1 0 0 0 1 1h11a1 1 0 0 0 1-1V6.5a1 1 0 0 0-1-1H15M9 4h6v3.5H9ZM9 13.5l2.2 2.2 4-4.2',
  };

  /// 종류를 고를 때의 한 줄.
  String get hint => switch (this) {
    MarketType.usedGoods => '쓰던 물건이나 새 제품을 팔아요',
    MarketType.groupBuy => '여럿이 모여 싸게 사고 나눠요',
    MarketType.meal => '같이 밥 먹을 사람을 구해요',
    MarketType.errand => '사례금을 주고 부탁해요',
  };

  String get placeLabel => this == MarketType.groupBuy ? '나눌 곳' : '만날 곳';
}

extension MarketItemLabel on MarketItem {
  String get priceText => price == 0 && type == MarketType.usedGoods ? '나눔' : '${commaText(price)}원';

  /// 지금 어떤 글인지. 참여한 학생에게는 내 상태가 먼저다.
  String get stateText => switch (type) {
    MarketType.usedGoods => status.label,
    _ when selected => isSold ? '일을 마쳤어요' : '내가 맡았어요',
    _ when canLeave => type == MarketType.errand ? '지원했어요' : '참여했어요',
    MarketType.errand when isAssigned => '맡을 학생을 찾았어요',
    _ when closed => '모집을 마쳤어요',
    MarketType.errand => '도와줄 학생을 찾고 있어요',
    _ => '모집 중',
  };

  /// 지금 유효한 상태라 짙게 보인다.
  bool get isActive => type == MarketType.usedGoods ? status == SaleStatus.onSale : !closed || canLeave;

  String get gatheredText => '$capacity명 중 $participantCount명';
}

/// "한 자리 남았어요".
String seatsLeftText(int left) => switch (left) {
  <= 0 => '모두 모였어요',
  <= 10 => '${_seatWords[left - 1]} 자리 남았어요',
  _ => '$left자리 남았어요',
};

/// 올리거나 지원한 때: "12분 전에 올렸어요", "방금 올렸어요".
String agoWith(DateTime at, String done) {
  final text = ago(at);
  return text == '방금' ? '$text $done' : '$text에 $done';
}

/// 기기의 시간대와 상관없는 서울 시각.
DateTime seoulTime(DateTime at) {
  final seoul = at.toUtc().add(const Duration(hours: 9));
  return DateTime(seoul.year, seoul.month, seoul.day, seoul.hour, seoul.minute);
}

bool isToday(DateTime at) => daysLeft(seoulTime(at)) == 0;

String dayText(DateTime at) => switch (daysLeft(seoulTime(at))) {
  0 => '오늘',
  1 => '내일',
  _ => monthDay(seoulTime(at)),
};

String clockText(DateTime at) {
  final seoul = seoulTime(at);
  return '${'${seoul.hour}'.padLeft(2, '0')}:${'${seoul.minute}'.padLeft(2, '0')}';
}

String whenText(DateTime at) => '${dayText(at)} ${clockText(at)}';

/// 목록의 마감: "오늘 22:00까지", "12월 28일까지".
String untilText(DateTime at) {
  final left = daysLeft(seoulTime(at));
  return left == 0 || left == 1 ? '${whenText(at)}까지' : '${dayText(at)}까지';
}
