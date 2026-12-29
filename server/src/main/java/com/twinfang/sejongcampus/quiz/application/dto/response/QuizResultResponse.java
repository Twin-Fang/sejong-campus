package com.twinfang.sejongcampus.quiz.application.dto.response;

import com.twinfang.sejongcampus.quiz.core.QuizFinishReason;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 지난 결과. 누가 무엇을 틀렸는지는 방장에게도 주지 않는다. 문제마다 맞힌 비율은 방장에게만 주는 questions의 counts에 있다 */
public record QuizResultResponse(UUID roomId, int round, String roomName, String quizTitle, boolean host, Instant finishedAt, QuizFinishReason finishReason,
    int completedCount, int questionCount, int playerCount, List<QuizRankResponse> ranking, List<QuizRevealResponse> questions) {
}
