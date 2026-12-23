package com.twinfang.sejongcampus.member.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

// 코드와 이름은 web/lib/interests.ts와 같다
@Getter
@RequiredArgsConstructor
public enum Interest {
  ACADEMIC("학사"),
  SCHOLARSHIP("장학금"),
  CONTEST("공모전·해커톤"),
  EXTRACURRICULAR("비교과 프로그램"),
  EXCHANGE("해외연수·교환학생"),
  INTERNSHIP("현장실습·인턴십"),
  RESEARCH("교내 연구"),
  CLUB("동아리·스터디"),
  STARTUP("창업 지원"),
  EDUCATION("교육·자격증"),
  ACTIVITY("대외활동·봉사"),
  GENERAL("일반");

  private final String label;
}
