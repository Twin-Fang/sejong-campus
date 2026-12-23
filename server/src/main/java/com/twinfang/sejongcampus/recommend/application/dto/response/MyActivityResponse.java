package com.twinfang.sejongcampus.recommend.application.dto.response;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import java.time.Instant;
import java.util.List;

public record MyActivityResponse(int eligibleNow, int saved, int closingThisWeek, Unlocks unlocks, List<Group> byCategory) {

  // 그 값을 넣으면 판정이 더 나오는 공지의 수
  public record Unlocks(int gpa, int language, int secondMajor) {
  }

  // chosen이 거짓이면 고르지 않았지만 저장하거나 열어 본 분야다
  public record Group(Interest code, String label, boolean chosen, int saved, int viewed, List<Item> notices) {
  }

  public record Item(NoticeSummaryResponse notice, Kind kind, Instant at) {
  }

  public enum Kind { SAVED, VIEWED }
}
