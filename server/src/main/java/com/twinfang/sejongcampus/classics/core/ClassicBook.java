package com.twinfang.sejongcampus.classics.core;

// lastScore는 떨어진 시험의 점수다. 학교가 점수를 적지 않았으면 null이다
public record ClassicBook(String code, String title, String author, String area, State state, Integer lastScore) {

  // RETRY는 한 번 더, USED_UP은 두 번 모두 응시해 더 볼 수 없는 책이다
  public enum State {
    NEW, RETRY, RESERVED, CERTIFIED, USED_UP
  }
}
