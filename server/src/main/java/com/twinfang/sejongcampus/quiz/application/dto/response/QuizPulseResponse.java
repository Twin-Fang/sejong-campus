package com.twinfang.sejongcampus.quiz.application.dto.response;

import com.twinfang.sejongcampus.quiz.core.QuizPhase;
import java.time.Instant;

/**
 * 화면이 1초마다 묻는 값. version이 달라졌으면 방을 다시 받는다. 사람이 답을 내는 것은 answeredCount만 바꾼다.
 * hostDeadline은 방장의 연결이 끊겼을 때만 있고, 그때까지 돌아오지 않으면 퀴즈가 끝난다(대기실이면 닫힌다)
 */
public record QuizPulseResponse(long version, QuizPhase phase, int number, int playerCount, int answeredCount, int watcherCount, boolean hostConnected,
    Instant hostDeadline, Instant now) {
}
