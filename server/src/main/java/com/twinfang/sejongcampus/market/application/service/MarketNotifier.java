package com.twinfang.sejongcampus.market.application.service;

import com.twinfang.sejongcampus.market.application.dto.response.MarketItemSummaryResponse;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Component;

/** 장터의 앱 알림. 커밋한 뒤에 보낸다 */
@Component
@RequiredArgsConstructor
class MarketNotifier {

  private final ApplicationEventPublisher eventPublisher;

  // 지원과 취소를 되풀이해도 한 학생에 한 번만 알린다
  void applied(UUID authorId, MarketItemSummaryResponse item, UUID applicantId) {
    send(authorId, "APPLIED:" + item.id() + ":" + applicantId, "심부름에 지원한 학생이 있어요", item);
  }

  // 다른 학생으로 바꿨다가 다시 고르면 또 알린다
  void selected(UUID memberId, MarketItemSummaryResponse item) {
    send(memberId, "SELECTED:" + item.id() + ":" + UUID.randomUUID(), "내가 심부름을 맡게 됐어요", item);
  }

  void notSelected(UUID memberId, MarketItemSummaryResponse item) {
    send(memberId, "NOT_SELECTED:" + item.id(), "지원한 심부름이 모집을 마쳤어요", item);
  }

  void full(UUID authorId, MarketItemSummaryResponse item) {
    send(authorId, "FULL:" + item.id(), "인원이 모두 모였어요", item);
  }

  private void send(UUID memberId, String key, String title, MarketItemSummaryResponse item) {
    eventPublisher.publishEvent(new NotificationRequested(memberId, NotificationKind.MARKET_UPDATE, "MARKET_" + key, title,
        item.title(), "/market/" + item.id()));
  }
}
