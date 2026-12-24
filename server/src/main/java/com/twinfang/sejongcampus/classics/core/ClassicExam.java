package com.twinfang.sejongcampus.classics.core;

import java.time.LocalDate;

// 예약할 수 있는 시험 한 번. id는 학교의 시험 번호이고, 신청 버튼이 없으면 null이다
public record ClassicExam(String id, LocalDate date, String start, String place, int applied, int capacity) {

  public boolean hasSeat() {
    return id != null && applied < capacity;
  }
}
