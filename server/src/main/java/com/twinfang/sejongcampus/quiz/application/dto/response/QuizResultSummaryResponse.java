package com.twinfang.sejongcampus.quiz.application.dto.response;

import com.twinfang.sejongcampus.quiz.core.QuizFinishReason;
import java.time.Instant;
import java.util.UUID;

/** 지난 결과 목록의 한 줄. host면 내가 연 방이다. myRank와 myCorrectCount는 풀지 않은 방장이면 null이다 */
public record QuizResultSummaryResponse(UUID roomId, int round, String roomName, String quizTitle, boolean host, Instant finishedAt,
    QuizFinishReason finishReason, int completedCount, int questionCount, int playerCount, Integer myRank, Integer myCorrectCount) {
}
