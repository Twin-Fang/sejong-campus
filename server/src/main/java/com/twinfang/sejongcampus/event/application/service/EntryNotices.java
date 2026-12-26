package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.club.application.service.ClubTimes;
import com.twinfang.sejongcampus.event.core.EntryEvent;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.Instant;
import java.util.Collection;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Component;

/** 행사가 학생에게 보내는 알림. 트랜잭션 안에서 부르면 저장된 뒤에 나간다 */
@Component
@RequiredArgsConstructor
class EntryNotices {

  private final ApplicationEventPublisher eventPublisher;

  void notifyOpening(EntryEvent event, Collection<UUID> memberIds) {
    publish(event, memberIds, NotificationKind.EVENT_OPEN, "OPEN:" + event.opensAt().toEpochMilli(), event.name() + " 신청이 곧 열려요",
        ClubTimes.format(event.opensAt()) + "에 열려요. 미리 들어와서 기다려 주세요.");
  }

  void notifyWon(EntryEvent event, Collection<UUID> memberIds) {
    publish(event, memberIds, NotificationKind.EVENT_RESULT, "RESULT", event.name() + "에 당첨됐어요", describe(event));
  }

  /** 한 사람은 한 행사에서 한 번만 자리를 넘겨받는다 */
  void notifyPromoted(EntryEvent event, Collection<UUID> memberIds) {
    boolean started = !Instant.now().isBefore(event.receiveStartsAt());
    publish(event, memberIds, NotificationKind.EVENT_SEAT, "SEAT", event.name() + "에 자리가 났어요",
        started ? EntryEvent.PROMOTED_LIMIT.toMinutes() + "분 안에 오면 받을 수 있어요. " + event.place() : describe(event));
  }

  void notifyCanceled(EntryEvent event, Collection<UUID> memberIds) {
    publish(event, memberIds, NotificationKind.EVENT_CANCELED, "CANCELED", event.name() + " 행사가 취소됐어요", describe(event));
  }

  private void publish(EntryEvent event, Collection<UUID> memberIds, NotificationKind kind, String key, String title, String body) {
    if (!memberIds.isEmpty()) {
      eventPublisher.publishEvent(new GroupNotificationRequested(memberIds, kind, "EVENT:" + event.id() + ":" + key, title, body,
          "/events/" + event.id()));
    }
  }

  private String describe(EntryEvent event) {
    return ClubTimes.format(event.receiveStartsAt()) + " · " + event.place();
  }
}
