package com.twinfang.sejongcampus.auth.core;

// 학교가 답은 했지만 이 학번과 비밀번호를 받아 주지 않았다. 다시 보내면 포털 계정이 잠길 수 있다. 연결 실패에는 쓰지 않는다
public class SchoolLoginRejectedException extends RuntimeException {

  public SchoolLoginRejectedException() {
    super("학교가 로그인을 거절했습니다");
  }
}
