package com.twinfang.sejongcampus.admin.application.dto.response;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/** counts에는 두 기간에 한 번이라도 쓴 것만 있다. finishedMarketPosts는 고른 기간과 상관없이 지금 상태다 */
public record UsageResponse(List<LocalDate> dates, Map<String, Usage> counts, List<FinishedMarketPosts> finishedMarketPosts) {

  // 학생 수처럼 겹치는 것을 빼고 세는 값은 total이 daily의 합보다 작다. previous는 바로 앞의 같은 길이 기간이다
  public record Usage(long total, long previous, List<Long> daily) {
  }

  // 숨긴 글은 빼고 센다
  public record FinishedMarketPosts(String type, long finished, long total) {
  }
}
