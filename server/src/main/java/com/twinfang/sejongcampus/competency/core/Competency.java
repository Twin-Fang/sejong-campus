package com.twinfang.sejongcampus.competency.core;

import java.util.List;

// 두드림의 세종핵심역량지수. 평균은 두드림이 계산해 준 값이다
public record Competency(List<Score> scores) {

  public record Score(String name, int mine, double majorAverage, double gradeAverage, double gradeMajorAverage) {
  }

  public int total() {
    return scores.stream().mapToInt(Score::mine).sum();
  }
}
