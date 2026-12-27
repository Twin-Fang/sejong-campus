import '../../../me/domain/entities/mission.dart';

/// 주는 방법: 경품 추첨, 경품 선착순, 크레딧 받기.
enum PromotionKind { raffle, firstCome, credit }

enum PromotionStage { now, soon, ended }

enum PrizeDelivery { gifticon, shipping }

/// 참여하기 전에 할 일.
enum PromotionCondition { none, saveNotice, writePost, makeMeet }

/// 나의 참여. [applied]는 응모하고 발표 전, [canceled]는 당첨이 취소된 것, [claimEnded]는 받는 기한이 지난 것이다.
enum PromotionOutcome { applied, won, lost, canceled, claimEnded }

typedef PromotionPrize = ({String name, int quantity, PrizeDelivery delivery});

/// 크레딧 이벤트에만 있는 값. [method]는 "CODE"나 "LINK"다.
typedef CreditEvent = ({int amount, int claimLimit, String method, String? url, MissionState state});

/// [appliedAt]은 추첨에 응모한 때, [number]는 선착순에서 받은 순서다. [wonAt]부터는 당첨됐을 때만 있다.
/// [claimedAt]은 기프티콘을 받았거나 받을 곳을 알려 준 때, [claimBy]는 받는 기한이다.
typedef MyPromotion = ({
  PromotionOutcome state,
  DateTime? appliedAt,
  int? number,
  DateTime? wonAt,
  String? prizeName,
  PrizeDelivery? delivery,
  DateTime? claimBy,
  DateTime? claimedAt,
  DateTime? sentAt,
});

/// 세종캠퍼스가 여는 이벤트 한 줄. 학생회와 동아리의 행사 신청은 features/event에 있다.
class PromotionSummary {
  const PromotionSummary({
    required this.id,
    required this.kind,
    required this.title,
    required this.description,
    required this.stage,
    required this.isStopped,
    required this.isSoldOut,
    required this.startsAt,
    required this.endsAt,
    required this.hasAlarm,
    required this.prizes,
    this.imageUrl,
    this.announceAt,
    this.credit,
    this.mine,
  });

  final String id;
  final PromotionKind kind;
  final String title;
  final String description;

  /// 없으면 캐릭터를 보인다.
  final String? imageUrl;
  final PromotionStage stage;
  final bool isStopped;
  final bool isSoldOut;
  final DateTime startsAt;
  final DateTime endsAt;

  /// 추첨에만 있다.
  final DateTime? announceAt;

  /// 여는 알림을 받기로 했는지.
  final bool hasAlarm;
  final List<PromotionPrize> prizes;
  final CreditEvent? credit;

  /// 참여했을 때만 있다.
  final MyPromotion? mine;

  /// 화면을 열어 둔 사이에 시각이 지나면 다시 받지 않아도 옮겨 간다.
  PromotionStage stageAt(DateTime now) {
    if (stage == PromotionStage.ended || !endsAt.isAfter(now)) return PromotionStage.ended;
    return startsAt.isAfter(now) ? PromotionStage.soon : PromotionStage.now;
  }

  PromotionSummary _soldOut() => PromotionSummary(
    id: id,
    kind: kind,
    title: title,
    description: description,
    imageUrl: imageUrl,
    stage: PromotionStage.ended,
    isStopped: isStopped,
    isSoldOut: true,
    startsAt: startsAt,
    endsAt: endsAt,
    announceAt: announceAt,
    hasAlarm: hasAlarm,
    prizes: prizes,
    credit: credit,
    mine: mine,
  );
}

typedef Promotions = ({DateTime serverTime, List<PromotionSummary> rows});

/// 받은 학생. [label]은 서버가 가운데를 가린 이름이다.
typedef PrizeWinners = ({String name, List<({String label, bool isMe})> people});

typedef PromotionRedraw = ({String prizeName, int count, String reason, DateTime drawnAt});

/// 모두에게 보이는 결과. [decidedAt]은 뽑은 때이거나 모두 나간 때다. 선착순이 다 나가지 않고 끝났으면 null이다.
typedef PromotionResult = ({
  DateTime? decidedAt,
  int applicantCount,
  List<PrizeWinners> prizes,
  List<PromotionRedraw> redraws,
});

/// 이벤트 하나와 나의 참여.
class Promotion {
  const Promotion({
    required this.summary,
    required this.serverTime,
    required this.condition,
    required this.conditionSince,
    required this.isConditionMet,
    this.claimBy,
    this.result,
  });

  final PromotionSummary summary;

  /// 이것으로 화면의 시계를 맞춘다.
  final DateTime serverTime;
  final DateTime? claimBy;
  final PromotionCondition condition;

  /// 이때부터 한 것만 센다.
  final DateTime conditionSince;
  final bool isConditionMet;

  /// 추첨은 발표한 뒤, 선착순은 끝난 뒤에 있다.
  final PromotionResult? result;

  /// 추첨을 발표할 때가 됐거나 될 것인데 아직 결과를 받지 못했다.
  bool get isAwaiting =>
      summary.kind == PromotionKind.raffle && !summary.isStopped && result == null && summary.announceAt != null;

  /// 다시 받기 전에 모두 나갔다고 먼저 알린다.
  Promotion soldOut() => Promotion(
    summary: summary._soldOut(),
    serverTime: serverTime,
    claimBy: claimBy,
    condition: condition,
    conditionSince: conditionSince,
    isConditionMet: isConditionMet,
    result: result,
  );
}

/// 당첨한 학생만 받는 기프티콘. [code]가 null이면 그림으로 받는다.
typedef Gifticon = ({String prizeName, String? code, String? usePlace, DateTime? useUntil, bool isUsed});

/// 실물 경품을 받을 곳.
typedef PrizeReceiver = ({String name, String phone, String address});
