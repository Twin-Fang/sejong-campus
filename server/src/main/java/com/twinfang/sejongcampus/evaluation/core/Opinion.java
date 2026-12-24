package com.twinfang.sejongcampus.evaluation.core;

// 학교 의견 게시판에 쓰는 강의의견. secret은 비밀글, anonymous는 실명 비공개다
public record Opinion(String good, String improve, String extra, boolean secret, boolean anonymous) {

  private static final int MIN_LENGTH = 20;

  // 학교는 빈칸, .., !!를 빼고 글자를 센다
  public boolean isLongEnough() {
    return length(good) >= MIN_LENGTH && length(improve) >= MIN_LENGTH;
  }

  private static int length(String text) {
    return text.replaceAll("!!|\\.\\.|\\s", "").length();
  }
}
