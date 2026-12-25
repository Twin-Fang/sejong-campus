package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.response.ClubInvitationResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubInviteResponse;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 로그인한 학생이 바로 부원이 되는 초대 링크. 동아리마다 하나이고 처음에는 꺼져 있다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubInviteService {

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubRepository clubRepository;
  private final ClubImages clubImages;

  @Transactional(readOnly = true)
  public ClubInviteResponse get(UUID clubId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return get(clubId);
  }

  /** 새로 만들면 옛 링크는 쓸 수 없다 */
  public ClubInviteResponse create(UUID clubId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return create(clubId);
  }

  public void delete(UUID clubId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    delete(clubId);
  }

  @Transactional(readOnly = true)
  public ClubInvitationResponse getInvitation(UUID memberId, String code) {
    UUID clubId = findClubId(code);
    return new ClubInvitationResponse(clubId, clubRepository.findById(clubId).orElseThrow(this::expired).getName(),
        clubImages.find(FilePurpose.CLUB_LOGO, List.of(clubId)).get(clubId), clubAccess.isMember(clubId, memberId));
  }

  /** 이미 부원이나 운영진이면 그대로 둔다 */
  public UUID join(UUID memberId, String code) {
    UUID clubId = findClubId(code);
    clubMemberRepository.lock(clubId);
    // 기다리는 동안 링크를 끄거나 새로 만들었을 수 있다
    findClubId(code);
    if (!clubAccess.isMember(clubId, memberId)) {
      clubMemberRepository.addMember(clubId, memberId);
    }
    return clubId;
  }

  // 아래는 권한을 부르는 쪽이 확인한다
  ClubInviteResponse get(UUID clubId) {
    return new ClubInviteResponse(clubMemberRepository.findInviteCode(clubId).map(this::toPath).orElse(null));
  }

  ClubInviteResponse create(UUID clubId) {
    String code = ClubCodes.create();
    clubMemberRepository.changeInviteCode(clubId, code);
    return new ClubInviteResponse(toPath(code));
  }

  void delete(UUID clubId) {
    clubMemberRepository.changeInviteCode(clubId, null);
  }

  private String toPath(String code) {
    return "/clubs/join?code=" + code;
  }

  private UUID findClubId(String code) {
    return clubMemberRepository.findClubIdByInviteCode(ClubCodes.normalize(code)).orElseThrow(this::expired);
  }

  private CustomException expired() {
    return new CustomException(ErrorCode.CLUB_INVITE_EXPIRED);
  }
}
