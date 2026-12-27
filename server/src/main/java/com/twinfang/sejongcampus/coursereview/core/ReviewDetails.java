package com.twinfang.sejongcampus.coursereview.core;

import com.twinfang.sejongcampus.academic.core.Term;

// 고르지 않아도 되는 항목. 고르지 않은 것은 null이다
public record ReviewDetails(Teamwork teamwork, Grading grading, Attendance attendance, Term term) {

  public static final ReviewDetails EMPTY = new ReviewDetails(null, null, null, null);
}
