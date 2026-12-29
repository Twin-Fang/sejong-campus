package com.twinfang.sejongcampus.quiz.application.dto.response;

import com.twinfang.sejongcampus.quiz.core.QuizPhase;
import java.time.Instant;
import java.util.UUID;

/** 내가 진행하던 방. hostDeadline까지 돌아가지 않으면 퀴즈가 끝난다(대기실이면 닫힌다) */
public record QuizHostingResponse(UUID id, String name, String quizTitle, QuizPhase phase, boolean hostConnected, Instant hostDeadline, Instant now) {
}
