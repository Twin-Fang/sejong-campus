package com.twinfang.sejongcampus.credit.application.dto.response;

import java.util.List;

// 답을 만들지 못해 돌려준 크레딧은 지급이 아니라 덜 쓴 것으로 센다. used에는 회수한 크레딧도 들어 있다
public record CreditStatsResponse(List<Row> rows, long freeQuestions) {

  public record Row(String label, long given, long used) {
  }
}
