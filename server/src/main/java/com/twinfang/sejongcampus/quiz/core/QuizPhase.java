package com.twinfang.sejongcampus.quiz.core;

/** 방의 단계. 화면이 받는 version이 단계가 바뀔 때마다 커지게 차례대로 둔다 */
public enum QuizPhase {
  LOBBY, READY, QUESTION, REVEAL, FINISHED, CLOSED;

  public boolean isPlaying() {
    return this == READY || this == QUESTION || this == REVEAL;
  }
}
