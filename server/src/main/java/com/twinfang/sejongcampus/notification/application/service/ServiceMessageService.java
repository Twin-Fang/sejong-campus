package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notification.application.dto.request.ServiceMessageRequest;
import com.twinfang.sejongcampus.notification.application.dto.response.ServiceMessageResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.ServiceMessagesResponse;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import com.twinfang.sejongcampus.notification.infrastructure.repository.ServiceMessageRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 점검과 장애 같은 운영 안내만 보낸다. 광고는 따로 동의를 받아야 한다
@Service
@RequiredArgsConstructor
public class ServiceMessageService {

  private final ServiceMessageRepository serviceMessageRepository;
  private final NotificationSettingService notificationSettingService;
  private final NotificationSender notificationSender;

  public ServiceMessagesResponse getMessages() {
    return new ServiceMessagesResponse(findRecipients().size(), serviceMessageRepository.findRecent());
  }

  public ServiceMessageResponse send(ServiceMessageRequest request, String adminName) {
    String title = request.title().strip();
    String body = request.body().strip();
    UUID id = serviceMessageRepository.create(title, body, adminName);
    List<UUID> recipients = findRecipients();
    int delivered = notificationSender.send(recipients, NotificationMessage.of(NotificationDomain.SERVICE, "SERVICE:" + id, title, body, null));
    return serviceMessageRepository.saveResult(id, recipients.size(), delivered);
  }

  private List<UUID> findRecipients() {
    return notificationSettingService.findReceivers().values().stream()
        .filter(setting -> setting.isOn(NotificationKind.SERVICE)).map(NotificationSetting::getMemberId).toList();
  }
}
