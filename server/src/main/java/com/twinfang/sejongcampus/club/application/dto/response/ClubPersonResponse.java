package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.PersonState;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.util.List;

/** 이름으로 보이는 한 사람. name은 "24학번 컴퓨터공학과 가나다" 꼴이다 */
public record ClubPersonResponse(String name, Avatar avatar, String photoUrl) {

  public static ClubPersonResponse of(String studentId, String major, String name, Avatar avatar, String photoUrl) {
    return new ClubPersonResponse(AuthorDisplay.FULL.label(studentId, major, name, null), avatar, photoUrl);
  }

  /** done이 같은 사람만 고른다 */
  public static List<ClubPersonResponse> listOf(List<PersonState> people, boolean done) {
    return people.stream().filter(it -> it.done() == done).map(it -> of(it.studentId(), it.major(), it.name(), it.avatar(), it.photoUrl())).toList();
  }
}
