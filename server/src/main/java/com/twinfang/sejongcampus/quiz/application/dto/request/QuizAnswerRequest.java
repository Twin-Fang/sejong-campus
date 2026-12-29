package com.twinfang.sejongcampus.quiz.application.dto.request;

import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** answer는 OX면 O나 X, CHOICE면 1부터 세는 보기의 번호, SHORT면 적은 답이다 */
public record QuizAnswerRequest(
    @NotNull @Min(1) Integer number,
    @NotBlank(message = "답을 고르거나 적어 주세요.")
    @Size(max = QuizQuestion.MAX_ANSWER_LENGTH, message = "답은 30자까지 적을 수 있어요.") String answer) {
}
