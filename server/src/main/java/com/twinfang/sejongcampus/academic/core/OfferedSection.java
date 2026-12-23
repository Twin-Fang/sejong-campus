package com.twinfang.sejongcampus.academic.core;

// 개설 강의의 분반 하나. schedule은 월수09:00-10:30처럼 학교가 적은 글 그대로이고, 아직 정해지지 않은 값은 null이다
public record OfferedSection(String section, String schedule, String instructor) {
}
