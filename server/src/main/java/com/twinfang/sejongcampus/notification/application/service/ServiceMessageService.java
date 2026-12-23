package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.notification.application.dto.request.ServiceMessageRequest;
import com.twinfang.sejongcampus.notification.application.dto.response.ServiceMessageResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.ServiceMessagesResponse;
import com.twinfang.sejongcampus.notification.core.NotificationType;
import com.twinfang.sejongcampus.notification.infrastructure.repository.ServiceMessageRepository;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

// 점검과 장애 같은 운영 안내만 보낸다. 광고는 따로 동의를 받아야 한다
@Slf4j
@Service
@RequiredArgsConstructor
public class ServiceMessageService {

  private final ServiceMessageRepository serviceMessageRepository;
  private final PushService pushService;

  public ServiceMessagesResponse getMessages() {
    return new ServiceMessagesResponse(serviceMessageRepository.countRecipients(), serviceMessageRepository.findRecent());
  }

  public ServiceMessageResponse send(ServiceMessageRequest request, String adminName) {
    String title = request.title().strip();
    String body = request.body().strip();
    UUID id = serviceMessageRepository.create(title, body, adminName);
    List<UUID> members = serviceMessageRepository.addToInbox(id);
    return serviceMessageRepository.saveResult(id, members.size(), push(members, title, body));
  }

  private int push(List<UUID> members, String title, String body) {
    try {
      return pushService.send(members, title, body, Map.of("type", NotificationType.SERVICE.name()));
    } catch (CustomException e) {
      log.warn("서비스 공지를 알림함에는 남겼지만 푸시를 보내지 못했습니다: {}", e.getErrorCode());
      return 0;
    }
  }
}
