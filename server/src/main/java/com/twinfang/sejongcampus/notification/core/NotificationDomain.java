package com.twinfang.sejongcampus.notification.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 알림 설정의 첫 화면에 보이는 묶음. 순서대로 보이고, 안드로이드에서는 알림 채널이 된다 */
@Getter
@RequiredArgsConstructor
public enum NotificationDomain {
  SAVED_NOTICE("저장한 공지"),
  NEW_NOTICE("새 공지"),
  CONTEST("대회와 공모전"),
  ACTIVITY("대외활동"),
  ACADEMIC("수업과 학사일정"),
  COURSE("내 과목"),
  COMMUNITY("커뮤니티"),
  MARKET("장터"),
  CHAT("채팅"),
  CLUB("동아리"),
  FRIEND("친구"),
  MEET("약속"),
  EVENT("행사"),
  STUDY("공부 타이머"),
  APPLICATION("내 신청"),
  SERVICE("서비스 공지");

  private final String label;
}
