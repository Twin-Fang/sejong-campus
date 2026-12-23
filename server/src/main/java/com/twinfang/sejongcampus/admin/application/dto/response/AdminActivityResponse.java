package com.twinfang.sejongcampus.admin.application.dto.response;

import java.time.Instant;
import java.util.List;

// 로그인 실패는 오늘 것만 남아 있다
public record AdminActivityResponse(List<LoginFailure> loginFailures, List<Instant> crawlFinishedAt) {

  public record LoginFailure(String studentId, String address, int failureCount) {
  }
}
