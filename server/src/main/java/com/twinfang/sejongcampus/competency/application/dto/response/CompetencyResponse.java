package com.twinfang.sejongcampus.competency.application.dto.response;

import com.twinfang.sejongcampus.competency.core.Competency;
import java.time.Instant;
import java.util.List;
import java.util.Map;

// 동의했지만 아직 점수를 받지 못했으면 result가, 비교할 회원이 적으면 ranking이 null이다
public record CompetencyResponse(boolean consented, Result result) {

  // averages에는 비교할 회원이 모인 기준만 있다
  public record Result(int total, List<Competency.Score> scores, Instant fetchedAt, Ranking ranking, List<Average> averages) {
  }

  // gapToNext는 바로 위 회원과의 점수 차이. 1등이면 null이다
  public record Ranking(int topPercent, int memberCount, Integer gapToNext) {
  }

  // values는 역량 이름마다 본인을 포함한 회원의 평균이다
  public record Average(Base base, int memberCount, Map<String, Double> values) {
  }

  public enum Base {
    ALL, MAJOR, GRADE
  }
}
