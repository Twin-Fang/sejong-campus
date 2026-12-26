package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.club.application.dto.request.ClubManagerRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubRosterEditRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubInviteResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubJoinHandledResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubJoinRequestsResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRosterAskedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubRosterResponse;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 운영진이 하는 일을 관리자가 모든 동아리에서 하고 기록을 남긴다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminClubManagementService {

  private final ClubManagerService clubManagerService;
  private final ClubInviteService clubInviteService;
  private final ClubJoinService clubJoinService;
  private final ClubRosterService clubRosterService;
  private final ClubRepository clubRepository;
  private final MemberRepository memberRepository;
  private final AdminActionRepository adminActionRepository;

  public void changeManager(UUID clubId, UUID memberId, ClubManagerRequest request, String adminName) {
    String clubName = clubName(clubId);
    clubManagerService.change(clubId, memberId, request);
    adminActionRepository.insert(adminName, AdminActionType.CLUB_MANAGER_CHANGE, studentId(memberId),
        clubName + " · " + request.grade().getLabel());
  }

  @Transactional(readOnly = true)
  public ClubInviteResponse getInvite(UUID clubId) {
    clubName(clubId);
    return clubInviteService.get(clubId);
  }

  public ClubInviteResponse createInvite(UUID clubId, String adminName) {
    adminActionRepository.insert(adminName, AdminActionType.CLUB_INVITE_CREATE, clubName(clubId));
    return clubInviteService.create(clubId);
  }

  public void deleteInvite(UUID clubId, String adminName) {
    adminActionRepository.insert(adminName, AdminActionType.CLUB_INVITE_DELETE, clubName(clubId));
    clubInviteService.delete(clubId);
  }

  public void changeAccepting(UUID clubId, boolean accepting, String adminName) {
    adminActionRepository.insert(adminName, accepting ? AdminActionType.CLUB_JOIN_OPEN : AdminActionType.CLUB_JOIN_CLOSE, clubName(clubId));
    clubInviteService.changeAccepting(clubId, accepting);
  }

  @Transactional(readOnly = true)
  public ClubJoinRequestsResponse getJoinRequests(UUID clubId) {
    clubName(clubId);
    return clubJoinService.getRequests(clubId);
  }

  public ClubJoinHandledResponse approveJoin(UUID clubId, List<UUID> ids, String adminName) {
    return recordJoin(adminName, AdminActionType.CLUB_JOIN_APPROVE, clubJoinService.approve(clubId, ids), clubId);
  }

  public ClubJoinHandledResponse rejectJoin(UUID clubId, List<UUID> ids, String reason, String adminName) {
    return recordJoin(adminName, AdminActionType.CLUB_JOIN_REJECT, clubJoinService.reject(clubId, ids, reason), clubId);
  }

  @Transactional(readOnly = true)
  public ClubRosterResponse getRoster(UUID clubId) {
    clubName(clubId);
    return clubRosterService.getRoster(clubId);
  }

  public ClubCsv downloadRoster(UUID clubId, String adminName) {
    adminActionRepository.insert(adminName, AdminActionType.CLUB_ROSTER_DOWNLOAD, clubName(clubId));
    return clubRosterService.download(clubId);
  }

  public ClubRosterAskedResponse askRoster(UUID clubId, String adminName) {
    adminActionRepository.insert(adminName, AdminActionType.CLUB_ROSTER_ASK, clubName(clubId));
    return clubRosterService.ask(clubId);
  }

  public void editRoster(UUID clubId, UUID id, ClubRosterEditRequest request, String adminName) {
    record(adminName, AdminActionType.CLUB_ROSTER_EDIT, clubRosterService.edit(clubId, id, request), clubId);
  }

  /** 기록에는 누구의 번호를 고쳤는지만 남기고 번호는 적지 않는다 */
  public void changeRosterPhone(UUID clubId, UUID id, String phone, String adminName) {
    record(adminName, AdminActionType.CLUB_ROSTER_PHONE, clubRosterService.changePhone(clubId, id, phone), clubId);
  }

  public void resetRoster(UUID clubId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_ROSTER_RESET, clubRosterService.reset(clubId, id), clubId);
  }

  public void resolveCorrection(UUID clubId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_ROSTER_RESOLVE, clubRosterService.resolveCorrection(clubId, id), clubId);
  }

  private ClubJoinHandledResponse recordJoin(String adminName, AdminActionType type, List<UUID> memberIds, UUID clubId) {
    memberIds.forEach(memberId -> record(adminName, type, memberId, clubId));
    return new ClubJoinHandledResponse(memberIds.size());
  }

  private void record(String adminName, AdminActionType type, UUID memberId, UUID clubId) {
    adminActionRepository.insert(adminName, type, studentId(memberId), clubName(clubId));
  }

  private String clubName(UUID clubId) {
    return clubRepository.findById(clubId).orElseThrow(this::notFound).getName();
  }

  private String studentId(UUID memberId) {
    return memberRepository.findById(memberId).orElseThrow(this::notFound).getStudentId();
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
