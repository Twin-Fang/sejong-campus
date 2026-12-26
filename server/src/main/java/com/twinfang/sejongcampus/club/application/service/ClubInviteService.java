package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.response.ClubInviteResponse;
import com.twinfang.sejongcampus.club.core.ClubJoinClosedBy;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.JoinState;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 가입 신청을 받는 초대 링크. 동아리마다 하나이고 처음에는 없다. 운영진은 보기만 하고 회장과 부회장이 바꾼다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubInviteService {

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;

  @Transactional(readOnly = true)
  public ClubInviteResponse get(UUID clubId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return get(clubId);
  }

  /** 새로 만들면 옛 링크는 쓸 수 없다 */
  public ClubInviteResponse create(UUID clubId, UUID managerId) {
    clubAccess.requireLeader(clubId, managerId);
    return create(clubId);
  }

  public void delete(UUID clubId, UUID managerId) {
    clubAccess.requireLeader(clubId, managerId);
    delete(clubId);
  }

  /** 꺼도 링크와 이미 들어온 신청은 그대로다 */
  public void changeAccepting(UUID clubId, UUID managerId, boolean accepting) {
    clubAccess.requireLeader(clubId, managerId);
    changeAccepting(clubId, accepting);
  }

  // 아래는 권한을 부르는 쪽이 확인한다
  ClubInviteResponse get(UUID clubId) {
    JoinState state = clubMemberRepository.getJoinState(clubId);
    return new ClubInviteResponse(clubMemberRepository.findInviteCode(clubId).map(code -> "/clubs/join?code=" + code).orElse(null),
        state.closedBy(), state.changesAt());
  }

  ClubInviteResponse create(UUID clubId) {
    clubMemberRepository.changeInviteCode(clubId, ClubCodes.create());
    return get(clubId);
  }

  void delete(UUID clubId) {
    clubMemberRepository.changeInviteCode(clubId, null);
  }

  void changeAccepting(UUID clubId, boolean accepting) {
    clubMemberRepository.changeJoinClosedBy(clubId, accepting ? null : ClubJoinClosedBy.MANUAL);
  }
}
