package com.twinfang.sejongcampus.academic.core;

import java.time.LocalDate;
import java.util.List;

// 학교에서 읽은 본인의 등록금과 장학금. 저장하지 않는다. semesters는 최근 학기부터 온다
public record SchoolFinance(long scholarshipTotal, List<Semester> semesters) {

  // 등록 내역이 없는 학기에 장학금만 받았으면 payment가 null이다
  public record Semester(Term term, Payment payment, List<Scholarship> scholarships) {
  }

  // billed는 등록금에서 deducted를 뺀 금액이고, 나눠 내거나 등록하지 않은 학기는 paid와 다르다
  public record Payment(long tuition, long deducted, long billed, long paid) {
  }

  // source는 교내, method는 사전감면처럼 학교가 적은 글이다. 지급일이 없으면 paidOn이 null이다
  public record Scholarship(String name, String source, String method, long amount, LocalDate paidOn) {
  }
}
