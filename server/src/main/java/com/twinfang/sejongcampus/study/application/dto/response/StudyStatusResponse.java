package com.twinfang.sejongcampus.study.application.dto.response;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/** 도는 기록이 없으면 running이 null이다. todaySeconds는 도는 기록의 now까지를 담는다. left는 오늘 마지막 기록이 앱을 나가서 끝났을 때만 있다 */
public record StudyStatusResponse(Instant now, Running running, long todaySeconds, LocalDate today, Left left) {

  public record Running(UUID id, Instant startedAt, Instant limitAt) {
  }

  public record Left(Instant endedAt, long seconds) {
  }
}
