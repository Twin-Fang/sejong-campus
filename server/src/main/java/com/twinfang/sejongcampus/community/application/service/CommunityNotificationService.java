package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.community.application.dto.response.NotificationResponse;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityNotificationRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class CommunityNotificationService {

  private final CommunityNotificationRepository notificationRepository;
  private final NotificationRepository inboxRepository;

  @Transactional(readOnly = true)
  public Page<NotificationResponse> getNotifications(UUID memberId, int page, int size) {
    return notificationRepository.find(memberId, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public int countUnread(UUID memberId) {
    return notificationRepository.countUnread(memberId);
  }

  public void read(UUID memberId, UUID notificationId) {
    notificationRepository.read(memberId, notificationId);
    inboxRepository.syncCommunityRead(memberId);
  }

  public void readAll(UUID memberId) {
    notificationRepository.readAll(memberId);
    inboxRepository.syncCommunityRead(memberId);
  }
}
