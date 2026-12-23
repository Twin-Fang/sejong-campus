package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.notification.core.NotificationType;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

// 알림함에 먼저 남기고 푸시를 보낸다. 푸시가 실패해도 알림함에서 볼 수 있다.
// FCM을 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션을 걸지 않는다
@Slf4j
@Component
@RequiredArgsConstructor
public class NotificationSender {

  private final NotificationService notificationService;
  private final PushService pushService;

  public void send(UUID memberId, NotificationType type, String key, String title, String body, List<UUID> noticeIds) {
    notificationService.create(memberId, type, key, title, body, noticeIds)
        .ifPresent(id -> push(memberId, type, title, body, id, noticeIds));
  }

  private void push(UUID memberId, NotificationType type, String title, String body, UUID id, List<UUID> noticeIds) {
    Map<String, String> data = new HashMap<>(Map.of("type", type.name(), "notificationId", id.toString()));
    if (noticeIds.size() == 1) {
      data.put("noticeId", noticeIds.getFirst().toString());
    }
    try {
      pushService.send(List.of(memberId), title, body, data);
    } catch (CustomException e) {
      log.warn("알림함에는 남겼지만 푸시를 보내지 못했습니다: {}", e.getErrorCode());
    }
  }
}
