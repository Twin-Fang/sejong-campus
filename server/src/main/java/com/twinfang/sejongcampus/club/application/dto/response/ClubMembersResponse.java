package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubGrade;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.PersonRow;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 부원 명단. 운영진이면서 부원인 학생은 양쪽에 모두 있다 */
public record ClubMembersResponse(List<Person> managers, List<Person> members) {

  /** id는 명단의 줄이다. role과 grade는 부원이면 null이고, studentId는 운영진이 볼 때만 있다. name은 "24학번 컴퓨터공학과 가나다" 꼴이다 */
  public record Person(UUID id, String name, Avatar avatar, String role, ClubGrade grade, String studentId, boolean mine, Instant joinedAt) {

    public static Person of(PersonRow row, UUID viewerId, boolean withStudentId) {
      return new Person(row.id(), AuthorDisplay.FULL.label(row.studentId(), row.major(), row.name(), null), row.avatar(), row.role(), row.grade(),
          withStudentId ? row.studentId() : null, row.memberId().equals(viewerId), row.joinedAt());
    }
  }
}
