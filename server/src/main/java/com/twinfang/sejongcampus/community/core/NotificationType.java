package com.twinfang.sejongcampus.community.core;

import com.twinfang.sejongcampus.notification.core.NotificationOption;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

@Getter
@RequiredArgsConstructor
public enum NotificationType {
  COMMENT(NotificationOption.COMMUNITY_COMMENT, "내 글에 댓글을"),
  REPLY(NotificationOption.COMMUNITY_REPLY, "내 댓글에 답글을");

  private final NotificationOption option;
  private final String object;
}
