package com.twinfang.sejongcampus.club.application.dto.response;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.twinfang.sejongcampus.club.core.ClubDivision;
import com.twinfang.sejongcampus.club.core.ClubKind;
import com.twinfang.sejongcampus.club.core.RecruitStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.Club;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.UUID;

/** recruit는 지금 모집하거나 곧 시작하는 모집 하나이고, 없으면 null이다 */
public record ClubSummaryResponse(UUID id, String name, ClubDivision division, ClubKind kind, String activity, String room,
    String summary, FileResponse logo, Recruit recruit) {

  public record Recruit(RecruitStatus status, LocalDate startsOn, @JsonFormat(pattern = "HH:mm") LocalTime startsTime, LocalDate endsOn,
      @JsonFormat(pattern = "HH:mm") LocalTime endsTime) {
  }

  public static ClubSummaryResponse of(Club club, FileResponse logo, Recruit recruit) {
    return new ClubSummaryResponse(club.getId(), club.getName(), club.getDivision(), club.getKind(), club.getActivity(), club.getRoom(),
        club.getSummary(), logo, recruit);
  }
}
