package com.twinfang.sejongcampus.admin.core;

/** 회원 목록을 마지막 접속으로 거르는 기준. ONLINE은 5분 안에, TODAY는 서울 날짜로 오늘 접속한 학생이다 */
public enum MemberSeen {
  ONLINE,
  TODAY
}
