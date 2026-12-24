package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import com.twinfang.sejongcampus.notification.application.dto.response.NotificationDetailResponse;
import com.twinfang.sejongcampus.notification.application.dto.response.NotificationResponse;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository.Outgoing;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class NotificationService {

  private final NotificationRepository notificationRepository;
  private final NoticeRepository noticeRepository;

  // 같은 key로 이미 알렸으면 비어 있다
  public Optional<Outgoing> create(UUID memberId, NotificationMessage message) {
    Optional<Outgoing> created = notificationRepository.create(memberId, message);
    created.ifPresent(notification -> {
      for (int i = 0; i < message.noticeIds().size(); i++) {
        notificationRepository.addNotice(notification.id(), message.noticeIds().get(i), i);
      }
    });
    return created;
  }

  @Transactional(readOnly = true)
  public Page<NotificationResponse> getNotifications(UUID memberId, int page, int size) {
    return notificationRepository.find(memberId, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public NotificationDetailResponse getNotification(UUID memberId, UUID id) {
    NotificationResponse notification = notificationRepository.findOne(memberId, id)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    List<UUID> noticeIds = notificationRepository.findNoticeIds(id);
    Map<UUID, Notice> notices = noticeRepository.findAllById(noticeIds).stream()
        .collect(Collectors.toMap(Notice::getId, Function.identity()));
    return new NotificationDetailResponse(notification,
        noticeIds.stream().map(notices::get).map(NoticeSummaryResponse::from).toList());
  }

  @Transactional(readOnly = true)
  public int countUnread(UUID memberId) {
    return notificationRepository.countUnread(memberId);
  }

  public void read(UUID memberId, UUID id) {
    notificationRepository.read(memberId, id);
  }

  public void readAll(UUID memberId) {
    notificationRepository.readAll(memberId);
  }
}
