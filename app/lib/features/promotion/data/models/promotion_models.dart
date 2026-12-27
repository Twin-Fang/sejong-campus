import '../../../me/domain/entities/mission.dart';
import '../../domain/entities/promotion.dart';

DateTime _time(Object? value) => DateTime.parse(value! as String);

DateTime? _timeOrNull(Object? value) => value == null ? null : _time(value);

/// 서버의 "FIRST_COME"은 앱의 firstCome이다.
T _byCode<T extends Enum>(List<T> values, Object? code) {
  final name = (code! as String).replaceAll('_', '').toLowerCase();
  return values.firstWhere((value) => value.name.toLowerCase() == name);
}

List<T> _list<T>(Object? rows, T Function(Map<String, dynamic> json) read) => [
  for (final row in (rows! as List).cast<Map<String, dynamic>>()) read(row),
];

T? _orNull<T>(Object? json, T Function(Map<String, dynamic> json) read) =>
    json == null ? null : read(json as Map<String, dynamic>);

/// 서버의 PromotionsResponse.
Promotions promotionsFromJson(Map<String, dynamic> json) =>
    (serverTime: _time(json['serverTime']), rows: _list(json['promotions'], _summary));

PromotionSummary _summary(Map<String, dynamic> json) => PromotionSummary(
  id: json['id'] as String,
  kind: _byCode(PromotionKind.values, json['kind']),
  title: json['title'] as String,
  description: json['description'] as String,
  imageUrl: json['imageUrl'] as String?,
  stage: _byCode(PromotionStage.values, json['stage']),
  isStopped: json['stopped'] as bool,
  isSoldOut: json['soldOut'] as bool,
  startsAt: _time(json['startsAt']),
  endsAt: _time(json['endsAt']),
  announceAt: _timeOrNull(json['announceAt']),
  hasAlarm: json['alarm'] as bool,
  prizes: _list(
    json['prizes'],
    (row) => (
      name: row['name'] as String,
      quantity: row['quantity'] as int,
      delivery: _byCode(PrizeDelivery.values, row['delivery']),
    ),
  ),
  credit: _orNull(
    json['credit'],
    (row) => (
      amount: row['amount'] as int,
      claimLimit: row['claimLimit'] as int,
      method: row['method'] as String,
      url: row['url'] as String?,
      state: _byCode(MissionState.values, row['state']),
    ),
  ),
  mine: _orNull(
    json['mine'],
    (row) => (
      state: _byCode(PromotionOutcome.values, row['state']),
      appliedAt: _timeOrNull(row['appliedAt']),
      number: row['number'] as int?,
      wonAt: _timeOrNull(row['wonAt']),
      prizeName: row['prizeName'] as String?,
      delivery: row['delivery'] == null ? null : _byCode(PrizeDelivery.values, row['delivery']),
      claimBy: _timeOrNull(row['claimBy']),
      claimedAt: _timeOrNull(row['claimedAt']),
      sentAt: _timeOrNull(row['sentAt']),
    ),
  ),
);

/// 서버의 PromotionResponse.
Promotion promotionFromJson(Map<String, dynamic> json) => Promotion(
  summary: _summary(json),
  serverTime: _time(json['serverTime']),
  claimBy: _timeOrNull(json['claimBy']),
  condition: _byCode(PromotionCondition.values, json['condition']),
  conditionSince: _time(json['conditionSince']),
  isConditionMet: json['conditionMet'] as bool,
  result: _orNull(
    json['result'],
    (row) => (
      decidedAt: _timeOrNull(row['decidedAt']),
      applicantCount: row['applicantCount'] as int,
      prizes: _list(
        row['prizes'],
        (prize) => (
          name: prize['name'] as String,
          people: _list(prize['people'], (one) => (label: one['label'] as String, isMe: one['me'] as bool)),
        ),
      ),
      redraws: _list(
        row['redraws'],
        (redraw) => (
          prizeName: redraw['prizeName'] as String,
          count: redraw['count'] as int,
          reason: redraw['reason'] as String,
          drawnAt: _time(redraw['drawnAt']),
        ),
      ),
    ),
  ),
);

/// 서버의 GifticonResponse.
Gifticon gifticonFromJson(Map<String, dynamic> json) => (
  prizeName: json['prizeName'] as String,
  code: json['code'] as String?,
  usePlace: json['usePlace'] as String?,
  useUntil: _timeOrNull(json['useUntil']),
  isUsed: json['used'] as bool,
);
