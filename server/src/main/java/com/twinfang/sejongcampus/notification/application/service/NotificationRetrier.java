package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository.Outgoing;
import java.util.List;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

// 보내지 못한 푸시를 1분, 2분, 3분 뒤에 다시 보낸다
@Slf4j
@Component
@RequiredArgsConstructor
class NotificationRetrier {

  private static final int BATCH_SIZE = 500;

  private final NotificationRepository notificationRepository;
  private final NotificationSender notificationSender;

  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "${app.notification.retry-delay:PT1M}")
  void retry() {
    List<Outgoing> retries = notificationRepository.claimRetries(BATCH_SIZE);
    if (!retries.isEmpty()) {
      int delivered = notificationSender.push(retries);
      log.info("보내지 못한 알림 {}개를 다시 보냈습니다 (받은 기기 {}대)", retries.size(), delivered);
    }
  }
}
