package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.community.application.dto.response.NotificationResponse;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityNotificationRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityNotificationRepository.Receiver;
import com.twinfang.sejongcampus.notification.application.service.NotificationSettingService;
import com.twinfang.sejongcampus.notification.application.service.PushService;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;

// 댓글이 저장된 뒤에 따로 보내서, FCM이 느리거나 실패해도 댓글은 바로 올라간다
@Slf4j
@Component
@RequiredArgsConstructor
public class CommunityPushNotifier {

  private static final int MAX_BODY_LENGTH = 100;

  private final CommunityNotificationRepository notificationRepository;
  private final NotificationSettingService notificationSettingService;
  private final PushService pushService;

  public record CommentCreated(UUID commentId) {
  }

  @Async
  @TransactionalEventListener
  public void notifyReceivers(CommentCreated event) {
    for (Receiver receiver : notificationRepository.findReceivers(event.commentId())) {
      notificationRepository.findVisible(receiver)
          .filter(notification -> notificationSettingService.isOn(receiver.memberId(), notification.type().getOption()))
          .ifPresent(notification -> push(receiver.memberId(), notification));
    }
  }

  // 앱은 type과 postId로 열 화면을 정한다
  private void push(UUID memberId, NotificationResponse notification) {
    String title = notification.author() + " 님이 " + notification.type().getObject() + " 남겼어요";
    try {
      pushService.send(List.of(memberId), title, shorten(notification.content()), Map.of("type", notification.type().getOption().name(),
          "postId", notification.postId().toString(), "communityNotificationId", notification.id().toString()));
    } catch (CustomException e) {
      log.warn("알림함에는 남겼지만 푸시를 보내지 못했습니다: {}", e.getErrorCode());
    }
  }

  private String shorten(String content) {
    return content.codePointCount(0, content.length()) <= MAX_BODY_LENGTH
        ? content : content.substring(0, content.offsetByCodePoints(0, MAX_BODY_LENGTH)) + "…";
  }
}
