package com.twinfang.sejongcampus.competency.core;

import java.util.List;

// 두드림의 세종핵심역량지수. 두드림이 주는 평균은 서로 맞지 않아 받지 않는다(#169)
public record Competency(List<Score> scores) {

  public record Score(String name, int mine) {
  }

  public int total() {
    return scores.stream().mapToInt(Score::mine).sum();
  }
}
