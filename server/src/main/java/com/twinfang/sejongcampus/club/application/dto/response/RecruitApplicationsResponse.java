package com.twinfang.sejongcampus.club.application.dto.response;

import com.fasterxml.jackson.annotation.JsonFormat;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;

/** 운영진이 보는 지원서 목록. 먼저 낸 지원서가 앞이다 */
public record RecruitApplicationsResponse(UUID postId, String title, LocalDate startsOn,
    @JsonFormat(pattern = "HH:mm") LocalTime startsTime, LocalDate endsOn, @JsonFormat(pattern = "HH:mm") LocalTime endsTime, Summary summary,
    List<RecruitApplicationResponse> applications) {

  /** undecided는 아직 정하지 않은 수, readyAccepted와 readyRejected는 정했지만 결과를 보내지 않은 수다 */
  public record Summary(int total, long undecided, long readyAccepted, long readyRejected, long sent) {
  }
}
