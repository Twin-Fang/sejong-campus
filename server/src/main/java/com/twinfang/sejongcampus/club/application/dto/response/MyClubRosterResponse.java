package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubAffiliation;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRosterRepository.RosterRow;

/** 부원이 확인하는 내 명부. track은 계열이고 correction은 내가 남긴 고칠 점이다 */
public record MyClubRosterResponse(String clubName, String studentId, String name, String track, String department, String enrollmentStatus,
    boolean confirmed, String correction) {

  public static MyClubRosterResponse of(String clubName, RosterRow row) {
    ClubAffiliation affiliation = ClubRosterResponse.affiliationOf(row);
    return new MyClubRosterResponse(clubName, row.studentId(), row.name(), affiliation.track(), affiliation.department(),
        row.enrollmentStatus(), row.confirmedAt() != null, row.correction());
  }
}
