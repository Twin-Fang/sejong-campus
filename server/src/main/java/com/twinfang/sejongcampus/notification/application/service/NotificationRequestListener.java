package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notification.core.NotificationMessage;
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
}
