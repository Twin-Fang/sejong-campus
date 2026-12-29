package com.twinfang.sejongcampus.quiz.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import java.util.UUID;

public record QuizRoomRequest(@NotNull UUID quizId, @NotNull @Valid QuizRoomSettings settings) {
}
