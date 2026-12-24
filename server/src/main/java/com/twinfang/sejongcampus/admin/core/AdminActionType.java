package com.twinfang.sejongcampus.admin.core;

public enum AdminActionType {
  // RESET_QUESTIONS는 이제 남기지 않지만, 남아 있는 기록을 읽으려면 있어야 한다
  VIEW, SUSPEND, LIFT, WITHDRAW, RESET_QUESTIONS, LOGIN_UNLOCK, EXAM_REMOVE,
  CHAT_VIEW, CHAT_HIDE, CHAT_RESTORE, CHAT_DISMISS,
  MARKET_HIDE, MARKET_RESTORE,
  CLUB_MEMBER_ADD, CLUB_MEMBER_REMOVE
}
