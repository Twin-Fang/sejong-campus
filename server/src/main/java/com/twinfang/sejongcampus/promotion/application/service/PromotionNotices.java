package com.twinfang.sejongcampus.promotion.application.service;

import com.twinfang.sejongcampus.club.application.service.ClubTimes;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.promotion.core.Promotion;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionRepository.OpeningRow;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Component;

/** 이벤트가 학생에게 보내는 알림. 트랜잭션 안에서 부르면 저장된 뒤에 나간다 */
@Component
@RequiredArgsConstructor
class PromotionNotices {

  private final ApplicationEventPublisher eventPublisher;

  void notifyOpening(OpeningRow event, Collection<UUID> memberIds) {
    publish(event.id(), memberIds, NotificationKind.PROMOTION_OPEN, "OPEN:" + event.startsAt().toEpochMilli(), event.title() + " 이벤트가 곧 열려요",
        ClubTimes.format(event.startsAt()) + "에 열려요. 미리 들어와서 기다려 주세요.");
  }

  void notifyWon(Promotion promotion, String prizeName, Instant claimBy, Collection<UUID> memberIds) {
    publish(promotion.id(), memberIds, NotificationKind.PROMOTION_RESULT, "WON", "축하해요, 당첨됐어요",
        promotion.title() + "에서 뽑혔어요. " + prizeName + ", " + ClubTimes.format(claimBy) + "까지 받아 주세요.");
  }

  void notifyLost(Promotion promotion, Collection<UUID> memberIds) {
    publish(promotion.id(), memberIds, NotificationKind.PROMOTION_RESULT, "LOST", promotion.title() + " 결과가 나왔어요",
        "이번에는 당첨되지 않았어요. 뽑은 과정은 이벤트에서 볼 수 있어요.");
  }

  void notifyCanceled(Promotion promotion, UUID memberId, String prizeName) {
    publish(promotion.id(), List.of(memberId), NotificationKind.PROMOTION_RESULT, "CANCELED", promotion.title() + " 당첨이 취소됐어요",
        prizeName + "의 당첨이 취소됐어요. 까닭은 이벤트에서 볼 수 있어요.");
  }

  void notifySent(Promotion promotion, UUID memberId, String prizeName) {
    publish(promotion.id(), List.of(memberId), NotificationKind.PROMOTION_RESULT, "SENT", "경품을 보냈어요",
        prizeName + ", 곧 도착해요. 적어 준 연락처와 주소는 지웠어요.");
  }

  private void publish(UUID id, Collection<UUID> memberIds, NotificationKind kind, String key, String title, String body) {
    if (!memberIds.isEmpty()) {
      eventPublisher.publishEvent(new GroupNotificationRequested(memberIds, kind, "PROMOTION:" + id + ":" + key, title, body, "/promotions/" + id));
    }
  }
}
