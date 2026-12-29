package com.twinfang.sejongcampus.quiz.application.dto.request;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

/** 방장의 화면에 보이던 문제의 번호. 대기실이면 0이다. 그사이 바뀌었으면 아무것도 하지 않아 여러 번 눌러도 한 번만 넘어간다 */
public record QuizNumberRequest(@NotNull @Min(0) Integer number) {
}
