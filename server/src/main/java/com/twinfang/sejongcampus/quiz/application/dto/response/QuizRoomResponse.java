package com.twinfang.sejongcampus.quiz.application.dto.response;

import com.twinfang.sejongcampus.quiz.core.QuizFinishReason;
import com.twinfang.sejongcampus.quiz.core.QuizKind;
import com.twinfang.sejongcampus.quiz.core.QuizPhase;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 함께 푸는 방. now는 서버의 시각이라 화면이 이 시각에 맞춰 센다. code는 방장과 들어온 학생에게만 준다.
 * phase가 CLOSED면 id, version, phase, host, closeReason, finishReason, now만 뜻이 있고, closeReason은 관리자가 닫았을 때 방장에게만 준다.
 * 닫힌 방의 finishReason이 HOST_LOST면 방장이 돌아오지 않은 것이다.
 * players는 LOBBY에서만, question은 READY부터 REVEAL까지, reveal은 REVEAL에서만, ranking은 REVEAL과 FINISHED에서, results는 FINISHED에서만 채운다
 */
public record QuizRoomResponse(UUID id, String code, String name, String quizTitle, int questionCount, boolean nicknameAllowed, boolean hostPlays,
    long version, QuizPhase phase, String closeReason, boolean host, boolean joined, int round, int playerCount, int answeredCount, int watcherCount,
    boolean hostConnected, Instant hostDeadline, List<Player> players, Question question, QuizRevealResponse reveal, List<QuizRankResponse> ranking,
    QuizFinishReason finishReason, int completedCount, List<QuizRevealResponse> results, Instant now) {

  /** id는 회원이 아니라 이 방의 참여자 id다. nameDetail은 실명이 같은 사람을 구분하는 학과나 "학과 23학번"이고, 구분할 것이 없으면 null이다 */
  public record Player(UUID id, String name, String nameDetail, boolean host, boolean mine) {
  }

  /** 지금 문제. startsAt 전(READY)에는 text, choices, imageUrl이 null이다. myAnswer는 내가 낸 답이고 맞았는지는 문제가 끝난 뒤 reveal에 있다 */
  public record Question(int number, QuizKind kind, int seconds, Instant startsAt, Instant endsAt, String text, List<String> choices, String imageUrl,
      String myAnswer) {
  }
}
