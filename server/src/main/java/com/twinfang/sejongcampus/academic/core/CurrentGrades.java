package com.twinfang.sejongcampus.academic.core;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

// 학교에서 읽은 이번 학기 성적. 저장하지 않는다. 성적 조회 기간이 아니면 open이 false이고 courses가 비어 있다
public record CurrentGrades(boolean open, Term term, LocalDate from, LocalDate to, List<Course> courses) {

  // POSTED가 아니면 grade와 score가 null이고 items가 비어 있다
  public record Course(
      String courseNumber, String name, String category, BigDecimal credits, State state, String grade, BigDecimal score, List<Item> items) {
  }

  // score는 100점 만점이고 weight는 총점에 들어가는 비율(%)이다
  public record Item(String name, BigDecimal weight, BigDecimal score) {
  }

  public enum State {
    POSTED, NOT_POSTED, EVALUATION_REQUIRED
  }
}
