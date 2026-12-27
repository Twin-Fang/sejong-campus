package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;

@Component
@RequiredArgsConstructor
class NotificationRequestListener {

  private final NotificationSettingService notificationSettingService;
  private final NotificationSender notificationSender;

  @Async
  @TransactionalEventListener
  void send(NotificationRequested request) {
    if (notificationSettingService.isOn(request.memberId(), request.kind())) {
      notificationSender.send(request.memberId(), NotificationMessage.of(request.kind().getDomain(), request.key(), request.title(),
          request.body(), request.path()));
    }
  }

  @Async
  @TransactionalEventListener
  void send(GroupNotificationRequested request) {
    Map<UUID, NotificationSetting> settings = notificationSettingService.findAll(request.memberIds());
    List<UUID> receivers = request.memberIds().stream().filter(id -> settings.get(id).isOn(request.kind())).toList();
    notificationSender.send(receivers, NotificationMessage.of(request.kind().getDomain(), request.key(), request.title(), request.body(),
        request.path()));
  }
}
