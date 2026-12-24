package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubDivision;
import com.twinfang.sejongcampus.club.core.ClubKind;
import com.twinfang.sejongcampus.club.infrastructure.entity.Club;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public record ClubResponse(UUID id, String name, ClubDivision division, ClubKind kind, String activity, String room, String summary,
    String description, String meeting, String fee, String channelUrl, FileResponse logo, String sourceUrl, LocalDate checkedOn,
    List<ClubPostResponse> posts) {

  public static ClubResponse of(Club club, FileResponse logo, List<ClubPostResponse> posts) {
    return new ClubResponse(club.getId(), club.getName(), club.getDivision(), club.getKind(), club.getActivity(), club.getRoom(),
        club.getSummary(), club.getDescription(), club.getMeeting(), club.getFee(), club.getChannelUrl(), logo, club.getSourceUrl(),
        club.getCheckedOn(), posts);
  }
}
