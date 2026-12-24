package com.twinfang.sejongcampus.community.core;

import com.twinfang.sejongcampus.notification.core.NotificationKind;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

@Getter
@RequiredArgsConstructor
public enum NotificationType {
  COMMENT(NotificationKind.COMMUNITY_COMMENT, "내 글에 댓글을"),
  REPLY(NotificationKind.COMMUNITY_REPLY, "내 댓글에 답글을");

  private final NotificationKind kind;
  private final String object;
}
