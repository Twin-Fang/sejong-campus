package com.twinfang.sejongcampus.quiz.application.dto.response;

import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import java.time.Instant;
import java.util.List;

/** questions는 방을 열 때 복사해 둔 문제라 퀴즈의 지금 문제와 다를 수 있다 */
public record AdminQuizRoomDetailResponse(AdminQuizRoomResponse room, List<Player> players, List<QuizQuestion> questions,
    List<AdminQuizReportResponse> reports) {

  public record Player(int round, String name, String studentId, String studentName, int correctCount, Instant joinedAt, Instant leftAt) {
  }
}
