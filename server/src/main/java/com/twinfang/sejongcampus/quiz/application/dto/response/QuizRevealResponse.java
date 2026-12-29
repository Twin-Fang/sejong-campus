package com.twinfang.sejongcampus.quiz.application.dto.response;

import com.twinfang.sejongcampus.quiz.core.QuizKind;
import java.util.List;
import java.util.Map;

/**
 * 끝난 문제. 정답을 담으므로 문제가 끝나기 전에는 만들지 않는다. counts는 정답을 보이는 단계(REVEAL)에서는 모두에게,
 * 마지막 순위와 지난 결과에서는 방장에게만 주고 다른 사람에게는 null이다.
 * myAnswer와 myCorrect는 답을 내지 않았거나 참여하지 않았으면 null이다
 */
public record QuizRevealResponse(int number, QuizKind kind, String text, List<String> choices, String imageUrl, int seconds, List<String> answers,
    String explanation, Counts counts, String myAnswer, Boolean myCorrect, Long myMillis) {

  /**
   * players는 함께 푸는 사람 모두(내지 않은 사람 포함)라서 비율은 이 수로 나눈다. correct, wrong, unanswered를 더하면 players다.
   * choices는 답(O와 X, 또는 1부터 세는 보기의 번호)마다 고른 사람 수이고, 단답형이면 틀린 답의 내용이 보이지 않게 null이다
   */
  public record Counts(int players, int correct, int wrong, int unanswered, Map<String, Integer> choices) {
  }
}
