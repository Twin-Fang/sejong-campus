package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubAffiliation;
import com.twinfang.sejongcampus.club.core.ClubPhone;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRosterRepository.RosterRow;

/** 부원이 확인하는 내 명부. track은 계열이고 correction은 내가 남긴 고칠 점이다. suggestedPhone은 이 명부에 저장한 phone이 없을 때 미리 채울, 내가 다른 동아리 명부에 적은 번호다 */
public record MyClubRosterResponse(String clubName, String studentId, String name, String track, String department, String enrollmentStatus,
    boolean confirmed, String correction, String phone, String suggestedPhone) {

  public static MyClubRosterResponse of(String clubName, RosterRow row, String suggestedPhone) {
    ClubAffiliation affiliation = ClubRosterResponse.affiliationOf(row);
    return new MyClubRosterResponse(clubName, row.studentId(), row.name(), affiliation.track(), affiliation.department(),
        row.enrollmentStatus(), row.confirmedAt() != null, row.correction(),
        ClubPhone.format(row.phone()), ClubPhone.format(suggestedPhone));
  }
}
