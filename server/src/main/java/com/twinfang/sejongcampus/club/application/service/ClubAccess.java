package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.core.ClubGrade;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 동아리에서 무엇을 할 수 있는지는 모두 여기서 정한다. 운영진은 부원이 할 수 있는 일을 모두 할 수 있다 */
@Component
@RequiredArgsConstructor
public class ClubAccess {

  private final ClubMemberRepository clubMemberRepository;

  /** 동아리를 보는 사람. 관리자는 회원이 아니라 memberId가 null이고 운영진이 보는 것을 모두 본다 */
  record Viewer(UUID memberId, boolean manager) {

    static final Viewer ADMIN = new Viewer(null, true);
  }

  Viewer asMember(UUID clubId, UUID memberId) {
    requireMember(clubId, memberId);
    return new Viewer(memberId, isManager(clubId, memberId));
  }

  Viewer asManager(UUID clubId, UUID memberId) {
    requireManager(clubId, memberId);
    return new Viewer(memberId, true);
  }

  boolean isManager(UUID clubId, UUID memberId) {
    return clubMemberRepository.findGrade(clubId, memberId).isPresent();
  }

  boolean isMember(UUID clubId, UUID memberId) {
    return clubMemberRepository.existsMember(clubId, memberId) || isManager(clubId, memberId);
  }

  /** 운영진의 권한을 준다 */
  public ClubGrade requireManager(UUID clubId, UUID memberId) {
    return clubMemberRepository.findGrade(clubId, memberId).orElseThrow(() -> new CustomException(ErrorCode.CLUB_MANAGER_ONLY));
  }

  /** 회장과 부회장. 세종캠퍼스가 보내는 안내를 본다 */
  ClubGrade requireLeader(UUID clubId, UUID memberId) {
    ClubGrade grade = requireManager(clubId, memberId);
    if (grade == ClubGrade.STAFF) {
      throw new CustomException(ErrorCode.CLUB_LEADER_ONLY);
    }
    return grade;
  }

  /**
   * 운영진을 정하거나 권한을 바꾸거나 뺄 수 있는지 확인한다. next가 null이면 빼는 일이다.
   * 부회장은 부원과 STAFF만 STAFF로 정하거나 뺄 수 있다. 회장이 자기 권한을 내려놓으려면 다른 사람을 회장으로 정해야 한다
   */
  void requireGradeChange(UUID clubId, UUID managerId, UUID targetId, ClubGrade next) {
    ClubGrade mine = requireLeader(clubId, managerId);
    if (mine == ClubGrade.PRESIDENT) {
      if (managerId.equals(targetId) && next != ClubGrade.PRESIDENT) {
        throw new CustomException(ErrorCode.CLUB_PRESIDENT_CANNOT_LEAVE);
      }
      return;
    }
    boolean aboveStaff = clubMemberRepository.findGrade(clubId, targetId).filter(it -> it != ClubGrade.STAFF).isPresent();
    if (aboveStaff || (next != null && next != ClubGrade.STAFF)) {
      throw new CustomException(ErrorCode.CLUB_PRESIDENT_ONLY);
    }
  }

  void requireMember(UUID clubId, UUID memberId) {
    if (!isMember(clubId, memberId)) {
      throw new CustomException(ErrorCode.CLUB_MEMBER_ONLY);
    }
  }
}
