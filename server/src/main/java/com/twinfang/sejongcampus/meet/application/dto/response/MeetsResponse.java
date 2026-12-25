package com.twinfang.sejongcampus.meet.application.dto.response;

import com.twinfang.sejongcampus.meet.core.MeetTime;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** 내가 만든 방과 참여한 방. 새것부터 준다 */
public record MeetsResponse(List<MeetSummary> created, List<MeetSummary> joined) {

  /** responded는 내가 시간을 골랐는지, confirmed는 정한 시간이고 정하기 전이면 null이다 */
  public record MeetSummary(UUID id, String name, String creatorName, List<LocalDate> dates, int participantCount, int respondedCount,
      boolean responded, MeetTime confirmed) {
  }
}
