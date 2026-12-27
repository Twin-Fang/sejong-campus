import '../../../core/errors/app_exception.dart';
import '../../../core/format.dart';
import '../../event/presentation/event_labels.dart';
import '../../me/domain/entities/mission.dart';
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/promotion.dart';

// 웹(web/lib/promotion.ts)과 같은 글이다. 기기 시각은 틀릴 수 있어 서버에 맞춘 지금([now])을 받는다.

String creditText(int amount) => '${commaText(amount)} 크레딧';

/// 참여하기 전에 할 일과 하러 갈 앱의 주소. 마치고 돌아오면 이 이벤트가 나오게 위에 쌓이는 화면을 고른다.
({String label, String path})? conditionOf(PromotionCondition condition) => switch (condition) {
  PromotionCondition.none => null,
  PromotionCondition.saveNotice => (label: '공지 하나 저장하기', path: '/notices'),
  PromotionCondition.writePost => (label: '게시판에 글 쓰기', path: '/community/write'),
  PromotionCondition.makeMeet => (label: '약속 하나 정하기', path: '/meets'),
};

/// 언제까지인지 말하는 한 줄. [isHot]이면 대표색으로 쓴다.
({String text, bool isHot}) whenOf(PromotionSummary it, DateTime now) {
  final stage = it.stageAt(now), announceAt = it.announceAt;
  final String text;
  if (it.isStopped) {
    text = '지금은 멈췄어요';
  } else if (it.isSoldOut) {
    text = '모두 나갔어요';
  } else if (stage == PromotionStage.soon) {
    text = '${atText(it.startsAt, now)}에 열려요';
  } else if (stage == PromotionStage.now) {
    final left = daysLeft(seoulTime(it.endsAt), seoulTime(now));
    text = left > 0 ? '$left일 남았어요' : '${atText(it.endsAt, now)}까지예요';
  } else if (announceAt != null && announceAt.isAfter(now)) {
    text = '${atText(announceAt, now)}에 발표해요';
  } else {
    text = '${monthDay(seoulTime(announceAt ?? it.endsAt))}에 ${announceAt == null ? '끝났어요' : '발표했어요'}';
  }
  return (text: text, isHot: stage != PromotionStage.ended);
}

/// 목록에서 제목 아래에 보이는 경품이나 크레딧.
String aboutText(PromotionSummary it) => switch (it.credit) {
  final credit? => '${creditText(credit.amount)} · 먼저 받는 ${peopleText(credit.claimLimit)}',
  null => it.prizes.map((prize) => '${prize.name} ${peopleText(prize.quantity)}').join(', '),
};

/// 목록에서 보이는 나의 참여. 참여하지 않았으면 null이다.
String? mineText(PromotionSummary it) {
  if (it.credit case final credit?) {
    return switch (credit.state) {
      MissionState.claimed => '크레딧을 받았어요',
      MissionState.ready => '크레딧을 받을 수 있어요',
      _ => null,
    };
  }
  final mine = it.mine;
  return switch (mine?.state) {
    null => null,
    PromotionOutcome.applied => '응모했어요',
    PromotionOutcome.won => _wonText(mine!),
    PromotionOutcome.lost => '이번에는 당첨되지 않았어요',
    PromotionOutcome.canceled => '당첨이 취소됐어요',
    PromotionOutcome.claimEnded => '받는 기한이 지났어요',
  };
}

// 실물의 claimedAt은 받을 곳을 알려 준 때라 아직 받은 것이 아니다
String _wonText(MyPromotion mine) {
  final sentAt = mine.sentAt;
  if (sentAt != null) return '${mine.prizeName}, ${monthDay(seoulTime(sentAt))}에 보냈어요';
  if (mine.claimedAt == null) return '${mine.prizeName}에 당첨됐어요';
  return '${mine.prizeName}, ${mine.delivery == PrizeDelivery.shipping ? '받을 곳을 알려 줬어요' : '받았어요'}';
}

/// 나의 결과. 응모하지 않았으면 발표했다고만 말한다.
({String big, String? note}) myResultText(PromotionSummary it, DateTime now) {
  final mine = it.mine;
  final by = mine?.claimBy == null ? '' : atText(mine!.claimBy!, now);
  return switch (mine?.state) {
    null => (big: '당첨한 학생을 뽑았어요', note: '응모하지 않은 이벤트예요'),
    PromotionOutcome.won when it.kind == PromotionKind.firstCome => (
      big: '${mine!.number}번째로 ${mine.delivery == PrizeDelivery.shipping ? '당첨됐어요' : '받았어요'}',
      note: mine.delivery != PrizeDelivery.shipping
          ? '${atText(mine.wonAt!, now)}에 받았어요'
          : mine.claimedAt == null
          ? '$by까지 받을 곳을 알려 주세요'
          : null, // 바로 아래의 경품 자리에 같은 말이 있다
    ),
    PromotionOutcome.won => (
      big: '${mine!.prizeName}에 당첨됐어요',
      note: mine.claimedAt == null
          ? '$by까지 받아 주세요'
          : mine.delivery == PrizeDelivery.shipping
          ? null
          : '${atText(mine.claimedAt!, now)}에 받았어요',
    ),
    PromotionOutcome.canceled => (big: '당첨이 취소됐어요', note: '까닭은 다시 뽑은 기록에 있어요'),
    PromotionOutcome.claimEnded => (big: '받는 기한이 지났어요', note: '$by까지 받을 수 있었어요'),
    PromotionOutcome.applied ||
    PromotionOutcome.lost => (big: '이번에는 당첨되지 않았어요', note: it.isStopped ? null : '받지 않은 경품이 있으면 다시 뽑고 알려 드려요'),
  };
}

/// 없는 이벤트이거나 주소가 틀렸다.
bool isPromotionGone(Object? error) => error is AppException && (error.statusCode == 404 || error.statusCode == 400);
