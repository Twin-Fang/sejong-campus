package com.twinfang.sejongcampus.gather.application.dto.response;

import java.util.List;

/** 가는 곳을 골랐을 때의 택시. 떠나는 시각이 가까운 순서다 */
public record TaxiListResponse(List<GatherSummaryResponse> same, List<Nearby> nearby) {

  /** distanceMeters는 고른 곳과 이 글의 도착이 얼마나 떨어져 있는지다 */
  public record Nearby(GatherSummaryResponse item, int distanceMeters) {
  }
}
