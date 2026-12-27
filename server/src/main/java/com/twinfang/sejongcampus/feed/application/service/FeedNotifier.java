package com.twinfang.sejongcampus.feed.application.service;

import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.feed.core.StickerType;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedNotificationRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedNotificationRepository.Actors;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedNotificationRepository.WrittenComment;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedTargetRepository;
import com.twinfang.sejongcampus.feed.infrastructure.repository.StoryStickerRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notification.application.service.NotificationSender;
import com.twinfang.sejongcampus.notification.application.service.NotificationSettingService;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import java.util.List;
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
  private final StoryStickerRepository stickerRepository;
  private final MemberRepository memberRepository;
  private final NotificationSettingService notificationSettingService;
  private final NotificationSender notificationSender;

  /** target은 글이나 스토리다 */
  record FeedLiked(FeedTarget target, UUID id, UUID authorId) {
  }

  record FeedCommentCreated(UUID commentId) {
  }

  record StoryMentioned(UUID storyId, UUID authorId) {
  }

  record StickerAnswered(UUID storyId, UUID stickerId, StickerType type, UUID authorId) {
  }

  /** 한 글이나 스토리의 좋아요는 알림 하나로 묶는다 */
  @Async
  @TransactionalEventListener
  void notifyLike(FeedLiked event) {
    if (!notificationSettingService.isOn(event.authorId(), NotificationKind.FEED_LIKE)
        || targetRepository.findVisibleAuthor(event.target(), event.id(), event.authorId()).isEmpty()) {
      return;
    }
    feedNotificationRepository.findLikes(event.target(), event.id(), event.authorId()).ifPresent(likes -> {
      String title = describe(likes);
      notificationSender.sendReplacing(event.authorId(), event.target() == FeedTarget.STORY
          ? toMessage(NotificationKind.FEED_LIKE, event.id(), title + " 내 스토리를 좋아해요", storyPath(event.authorId(), event.id()))
          : toMessage(NotificationKind.FEED_LIKE, event.id(), title + " 내 사진을 좋아해요", postPath(event.id())));
    });
  }

  /** 언급된 학생이 스토리를 볼 수 없으면 알리지 않는다 */
  @Async
  @TransactionalEventListener
  void notifyMention(StoryMentioned event) {
    List<UUID> receivers = stickerRepository.findMentioned(event.storyId()).stream()
        .filter(receiver -> notificationSettingService.isOn(receiver, NotificationKind.STORY_MENTION)
            && targetRepository.findVisibleAuthor(FeedTarget.STORY, event.storyId(), receiver).isPresent())
        .toList();
    if (!receivers.isEmpty()) {
      memberRepository.findById(event.authorId()).ifPresent(author -> receivers.forEach(receiver -> notificationSender.send(receiver,
          toMessage(NotificationKind.STORY_MENTION, event.storyId(), author.getName() + " 님이 스토리에서 나를 언급했어요", storyPath(event.authorId(), event.storyId())))));
    }
  }

  /** 한 스티커의 답은 알림 하나로 묶는다. 무엇을 골랐거나 썼는지는 적지 않는다 */
  @Async
  @TransactionalEventListener
  void notifyAnswer(StickerAnswered event) {
    if (!notificationSettingService.isOn(event.authorId(), NotificationKind.STORY_ANSWER)
        || targetRepository.findVisibleAuthor(FeedTarget.STORY, event.storyId(), event.authorId()).isEmpty()) {
      return;
    }
    String answered = switch (event.type()) {
      case POLL -> " 내 설문에 답했어요";
      case QUESTION -> " 내 질문에 답했어요";
      default -> " 내 스토리에 이모지로 답했어요";
    };
    feedNotificationRepository.findAnswers(event.stickerId(), event.authorId()).ifPresent(people -> notificationSender.sendReplacing(event.authorId(),
        toMessage(NotificationKind.STORY_ANSWER, event.stickerId(), describe(people) + answered, storyPath(event.authorId(), event.storyId()))));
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

  private String describe(Actors people) {
    return people.latestName() + " 님" + (people.count() > 1 ? " 외 " + (people.count() - 1) + "명이" : "이");
  }

  private String storyPath(UUID authorId, UUID storyId) {
    return "/community/stories/" + authorId + "?story=" + storyId;
  }

  private String ownerOf(String accountName) {
    return accountName == null ? "내" : accountName;
  }

  private void send(UUID receiverId, UUID commentId, WrittenComment comment, NotificationKind kind, String title) {
    if (!receiverId.equals(comment.authorId()) && notificationSettingService.isOn(receiverId, kind)
        && targetRepository.findVisibleAuthor(FeedTarget.FEED_COMMENT, commentId, receiverId).isPresent()) {
      notificationSender.send(receiverId, toMessage(kind, commentId, title, postPath(comment.postId())));
    }
  }

  private NotificationMessage toMessage(NotificationKind kind, UUID keyId, String title, String path) {
    return NotificationMessage.of(kind.getDomain(), kind + ":" + keyId, title, BODY, path);
  }

  private String postPath(UUID postId) {
    return "/community/feed/" + postId;
  }
}
