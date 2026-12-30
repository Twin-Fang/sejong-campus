package com.twinfang.sejongcampus.exam.application.dto.request;

import jakarta.validation.constraints.NotNull;

// allowed면 그 학생이 같은 파일을 올릴 수 있다
public record ExamBlockRequest(@NotNull Boolean allowed) {
}
