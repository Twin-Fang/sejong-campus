package com.twinfang.sejongcampus.space.core;

// 지금 쓰는 열람실 좌석. 쓰는 좌석이 없으면 seat가, 제재가 없으면 penalty가 null이다
public record MySeat(Seat seat, String penalty) {

  // time은 학교가 적은 사용시간(14:00~20:00)이다
  public record Seat(String room, int number, String time, int extensions) {
  }
}
