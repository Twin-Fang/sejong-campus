package com.twinfang.sejongcampus.academic.core;

// 개설 강의의 분반 하나. 학과가 다르면 분반 번호가 같아도 시간과 교수가 다른 강의다.
// schedule은 월수09:00-10:30처럼 학교가 적은 글 그대로이고, 아직 정해지지 않은 값은 null이다
public record OfferedSection(String section, String department, String schedule, String instructor) {
}
