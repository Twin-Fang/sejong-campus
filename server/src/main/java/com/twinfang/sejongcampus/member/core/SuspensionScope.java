package com.twinfang.sejongcampus.member.core;

// 커뮤니티 정지는 글과 댓글 쓰기만, 족보 정지는 판매만 막고, 서비스 정지는 로그인부터 막는다
public enum SuspensionScope {
  COMMUNITY, SERVICE, EXAM
}
