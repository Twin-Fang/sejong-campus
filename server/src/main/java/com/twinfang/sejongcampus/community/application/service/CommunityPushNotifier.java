package com.twinfang.sejongcampus.community.application.service;

import com.twinfang.sejongcampus.community.application.dto.response.NotificationResponse;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityNotificationRepository;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityNotificationRepository.Receiver;
import com.twinfang.sejongcampus.notification.application.service.NotificationSender;
import com.twinfang.sejongcampus.notification.application.service.NotificationSettingService;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;

// 댓글이 저장된 뒤에 따로 보내서, FCM이 느리거나 실패해도 댓글은 바로 올라간다
@Component
@RequiredArgsConstructor
public class CommunityPushNotifier {

  private final CommunityNotificationRepository notificationRepository;
  private final NotificationSettingService notificationSettingService;
  private final NotificationSender notificationSender;

  public record CommentCreated(UUID commentId) {
  }

  @Async
  @TransactionalEventListener
  public void notifyReceivers(CommentCreated event) {
    for (Receiver receiver : notificationRepository.findReceivers(event.commentId())) {
      notificationRepository.findVisible(receiver)
          .filter(notification -> notificationSettingService.isOn(receiver.memberId(), notification.type().getKind()))
          .ifPresent(notification -> notificationSender.send(receiver.memberId(), toMessage(notification)));
    }
  }

  // 댓글이 지워지거나 가려져도 알림함에 남지 않게, 댓글 내용 대신 글 제목을 적는다
  private NotificationMessage toMessage(NotificationResponse notification) {
    return NotificationMessage.of(NotificationDomain.COMMUNITY, "COMMUNITY:" + notification.id(),
        notification.author() + " 님이 " + notification.type().getObject() + " 남겼어요", notification.postTitle(),
        "/community/" + notification.postId());
  }
}
