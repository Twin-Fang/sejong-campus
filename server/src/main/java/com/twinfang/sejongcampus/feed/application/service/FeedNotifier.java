package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedNotificationRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedNotificationRepository.WrittenComment;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository;
import com.twinfang.sejongcampus.notification.application.service.NotificationSender;
import com.twinfang.sejongcampus.notification.application.service.NotificationSettingService;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;

/** 피드의 알림. 저장된 뒤에 따로 보내서, 푸시가 느리거나 실패해도 좋아요와 댓글은 바로 끝난다 */
@Component
@RequiredArgsConstructor
class FeedNotifier {

  // 글이나 댓글이 지워지거나 친구를 끊어도 알림함에 남지 않게 내용을 적지 않는다
  private static final String BODY = "사진을 열어 확인해 보세요.";

  private final FeedNotificationRepository feedNotificationRepository;
  private final FeedTargetRepository targetRepository;
  private final NotificationSettingService notificationSettingService;
  private final NotificationSender notificationSender;

  record FeedPostLiked(UUID postId, UUID authorId) {
  }

  record FeedCommentCreated(UUID commentId) {
  }

  /** 한 글의 좋아요는 알림 하나로 묶는다 */
  @Async
  @TransactionalEventListener
  void notifyLike(FeedPostLiked event) {
    if (!notificationSettingService.isOn(event.authorId(), NotificationKind.FEED_LIKE)
        || targetRepository.findVisibleAuthor(FeedTarget.FEED_POST, event.postId(), event.authorId()).isEmpty()) {
      return;
    }
    feedNotificationRepository.findLikes(event.postId(), event.authorId()).ifPresent(likes -> {
      String others = likes.count() > 1 ? " 외 " + (likes.count() - 1) + "명이" : "이";
      notificationSender.sendReplacing(event.authorId(), toMessage(NotificationKind.FEED_LIKE, event.postId(), event.postId(),
          likes.latestName() + " 님" + others + " 내 사진을 좋아해요"));
    });
  }

  /** 답글은 댓글 쓴 학생에게, 댓글과 답글은 글을 올린 학생에게 알린다. 단체로 올렸으면 실제로 올린 학생이 받는다. 둘이 같으면 답글 알림 하나만 보낸다 */
  @Async
  @TransactionalEventListener
  void notifyComment(FeedCommentCreated event) {
    feedNotificationRepository.findComment(event.commentId()).ifPresent(comment -> {
      String author = comment.authorName() + (comment.fromAccount() ? "에서 " : " 님이 ");
      if (comment.parentReceiverId() != null) {
        send(comment.parentReceiverId(), event.commentId(), comment, NotificationKind.FEED_REPLY,
            author + ownerOf(comment.parentAccountName()) + " 댓글에 답글을 남겼어요");
      }
      if (comment.postReceiverId() != null && !comment.postReceiverId().equals(comment.parentReceiverId())) {
        send(comment.postReceiverId(), event.commentId(), comment, NotificationKind.FEED_COMMENT,
            author + ownerOf(comment.postAccountName()) + " 사진에 댓글을 남겼어요");
      }
    });
  }

  private String ownerOf(String accountName) {
    return accountName == null ? "내" : accountName;
  }

  private void send(UUID receiverId, UUID commentId, WrittenComment comment, NotificationKind kind, String title) {
    if (!receiverId.equals(comment.authorId()) && notificationSettingService.isOn(receiverId, kind)
        && targetRepository.findVisibleAuthor(FeedTarget.FEED_COMMENT, commentId, receiverId).isPresent()) {
      notificationSender.send(receiverId, toMessage(kind, commentId, comment.postId(), title));
    }
  }

  private NotificationMessage toMessage(NotificationKind kind, UUID keyId, UUID postId, String title) {
    return NotificationMessage.of(kind.getDomain(), kind + ":" + keyId, title, BODY, "/community/feed/" + postId);
  }
}
