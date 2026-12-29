package com.twinfang.sejongcampus.quiz.application.dto.response;

import com.twinfang.sejongcampus.quiz.core.QuizPhase;
import java.time.Instant;
import java.util.UUID;

/** studentId와 studentName은 방장이고 탈퇴했으면 null이다. quizId는 퀴즈를 지웠으면 null이다 */
public record AdminQuizRoomResponse(UUID id, String code, String name, UUID quizId, String quizTitle, String studentId, String studentName,
    boolean nicknameAllowed, boolean hostPlays, QuizPhase phase, int round, int number, int questionCount, int playerCount, int watcherCount,
    int reportCount, int openReportCount, String closeReason, Instant createdAt) {
}
