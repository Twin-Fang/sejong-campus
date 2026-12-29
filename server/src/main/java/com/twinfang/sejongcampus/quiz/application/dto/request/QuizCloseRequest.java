package com.twinfang.sejongcampus.quiz.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** 관리자가 퀴즈를 숨기거나 방을 닫는 까닭. 만든 학생이나 방장에게 보인다 */
public record QuizCloseRequest(@NotBlank(message = "까닭을 적어 주세요.") @Size(max = 100, message = "까닭은 100자까지 적을 수 있어요.") String reason) {
}
