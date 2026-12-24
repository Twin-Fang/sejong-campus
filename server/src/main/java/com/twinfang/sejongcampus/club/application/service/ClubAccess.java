package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 동아리에서 무엇을 할 수 있는지는 모두 여기서 정한다. 운영진은 부원이 할 수 있는 일을 모두 할 수 있다 */
@Component
@RequiredArgsConstructor
class ClubAccess {

  private final ClubMemberRepository clubMemberRepository;

  boolean isManager(UUID clubId, UUID memberId) {
    return clubMemberRepository.findRole(clubId, memberId).isPresent();
  }

  boolean isMember(UUID clubId, UUID memberId) {
    return clubMemberRepository.existsMember(clubId, memberId) || isManager(clubId, memberId);
  }

  /** 운영진이 맡은 일을 준다 */
  String requireManager(UUID clubId, UUID memberId) {
    return clubMemberRepository.findRole(clubId, memberId).orElseThrow(() -> new CustomException(ErrorCode.CLUB_MANAGER_ONLY));
  }

  void requireMember(UUID clubId, UUID memberId) {
    if (!isMember(clubId, memberId)) {
      throw new CustomException(ErrorCode.CLUB_MEMBER_ONLY);
    }
  }
}
