package com.twinfang.sejongcampus.notification.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

// 관심 분야와 키워드 목록을 뺀, 켜고 끄는 알림 종류
@Getter
@RequiredArgsConstructor
public enum NotificationOption {
  SAVED_DEADLINE_3_DAYS("저장한 공지", "마감 3일 전", true),
  SAVED_DEADLINE_1_DAY("저장한 공지", "마감 하루 전", true),
  SAVED_DEADLINE_CHANGED("저장한 공지", "마감일이 바뀌었을 때", true),
  KEYWORD("관심 있는 소식", "내 키워드", true),
  ELIGIBLE_ONLY("관심 있는 소식", "내 조건에 맞는 것만", false),
  EXTERNAL_RECOMMENDATION("관심 있는 소식", "대외활동과 공모전 추천", false),
  UPCOMING_NOTICE("학교 일정", "곧 올라올 학사 공지", true),
  CLUB_RECRUIT("동아리", "저장한 동아리의 모집", true),
  COMMUNITY_COMMENT("커뮤니티", "내 글의 댓글", true),
  COMMUNITY_REPLY("커뮤니티", "내 댓글의 답글", true),
  SERVICE("서비스 공지", "점검과 장애 안내", true);

  private final String group;
  private final String label;
  private final boolean defaultEnabled;
}
