package com.twinfang.sejongcampus.quiz.application.dto.request;

import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;

/** 퀴즈 전체. 만드는 중에는 제목이 비어 있거나 문제가 없어도 된다. updatedAt은 고치는 화면이 마지막으로 받은 값이고, 보내면 그 뒤에 바뀐 퀴즈를 덮어쓰지 않는다 */
public record QuizRequest(
    @NotNull @Size(max = 40, message = "제목은 40자까지 적을 수 있어요.") String title,
    @NotNull @Size(max = 50, message = "문제는 50개까지 만들 수 있어요.") List<@NotNull @Valid QuizQuestion> questions,
    Instant updatedAt) {
}
