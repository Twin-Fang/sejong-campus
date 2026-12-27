package com.twinfang.sejongcampus.academic.core;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import java.time.LocalDate;
import java.util.Comparator;

// code는 학교의 학기 코드다. 1학기는 10, 2학기는 20이고 계절학기는 그 사이의 값이다
// 성적과 함께 JSON으로 저장한다. 전에 regular가 들어간 채 저장된 성적도 읽는다
@JsonIgnoreProperties(ignoreUnknown = true)
public record Term(int year, String code, String name) implements Comparable<Term> {

  // 1월과 2월은 지난해 2학기로 본다
  public static Term at(LocalDate date) {
    int month = date.getMonthValue();
    if (month >= 3 && month <= 8) {
      return new Term(date.getYear(), "10", "1학기");
    }
    return new Term(month <= 2 ? date.getYear() - 1 : date.getYear(), "20", "2학기");
  }

  // 계절학기를 건너뛴 다음 정규 학기
  public Term nextRegular() {
    return "10".equals(code) ? new Term(year, "20", "2학기") : new Term(year + 1, "10", "1학기");
  }

  // 계절학기가 아닌 1학기와 2학기
  @JsonIgnore
  public boolean isRegular() {
    return "10".equals(code) || "20".equals(code);
  }

  @Override
  public int compareTo(Term other) {
    return Comparator.comparingInt(Term::year).thenComparing(Term::code).compare(this, other);
  }
}
