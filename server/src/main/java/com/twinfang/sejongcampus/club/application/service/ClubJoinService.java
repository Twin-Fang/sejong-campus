package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.response.ClubInvitationResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubJoinHandledResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubJoinRequestsResponse;
import com.twinfang.sejongcampus.club.core.ClubJoinStatus;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubJoinRequestRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubJoinRequestRepository.MyRequest;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.Manager;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 초대 링크로 들어온 가입 신청. 회장과 부회장이 승인하면 부원이 된다. 바꾸는 일은 동아리를 잠그고 한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubJoinService {

  // 사용자가 정한 글이라 화면의 다른 글과 말투가 다르다
  private static final String DEFAULT_REJECT_REASON = "관심을 가지고 지원해 주셔서 감사합니다. 아쉽게도 이번에는 함께하기 어렵게 되었습니다. "
      + "귀한 시간을 내어 지원해 주신 점 다시 한번 감사드리며, 앞으로의 활동을 응원하겠습니다.";

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubJoinRequestRepository requestRepository;
  private final ClubMembershipService membershipService;
  private final ClubImages clubImages;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public ClubInvitationResponse getInvitation(UUID memberId, String code) {
    return toInvitation(findClubId(code), memberId);
  }

  /** 링크 없이 결과 알림에서 여는 화면. 신청한 적이 있거나 부원일 때만 볼 수 있다 */
  @Transactional(readOnly = true)
  public ClubInvitationResponse getMine(UUID memberId, UUID clubId) {
    if (!clubAccess.isMember(clubId, memberId)) {
      requireRequest(clubId, memberId);
    }
    return toInvitation(clubId, memberId);
  }

  public ClubInvitationResponse request(UUID memberId, String code) {
    UUID clubId = findClubId(code);
    clubMemberRepository.lock(clubId);
    // 기다리는 동안 링크를 지우거나 새로 만들었을 수 있다
    findClubId(code);
    return request(memberId, clubId);
  }

  /** 거절된 학생이 링크 없이 다시 신청한다 */
  public ClubInvitationResponse requestAgain(UUID memberId, UUID clubId) {
    clubMemberRepository.lock(clubId);
    requireRequest(clubId, memberId);
    return request(memberId, clubId);
  }

  public void cancel(UUID memberId, UUID clubId) {
    clubMemberRepository.lock(clubId);
    if (!requestRepository.cancel(clubId, memberId)) {
      throw new CustomException(ErrorCode.CLUB_JOIN_HANDLED);
    }
  }

  @Transactional(readOnly = true)
  public ClubJoinRequestsResponse getRequests(UUID clubId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return getRequests(clubId);
  }

  public ClubJoinHandledResponse approve(UUID clubId, List<UUID> ids, UUID managerId) {
    clubAccess.requireLeader(clubId, managerId);
    return new ClubJoinHandledResponse(approve(clubId, ids).size());
  }

  public ClubJoinHandledResponse reject(UUID clubId, List<UUID> ids, String reason, UUID managerId) {
    clubAccess.requireLeader(clubId, managerId);
    return new ClubJoinHandledResponse(reject(clubId, ids, reason).size());
  }

  // 아래는 권한을 부르는 쪽이 확인한다
  ClubJoinRequestsResponse getRequests(UUID clubId) {
    return new ClubJoinRequestsResponse(clubMemberRepository.isAcceptingJoinRequests(clubId), DEFAULT_REJECT_REASON, requestRepository.findPending(clubId));
  }

  /** 승인한 회원을 준다. 고른 신청이 모두 처리됐거나 취소됐으면 실패한다 */
  List<UUID> approve(UUID clubId, List<UUID> ids) {
    clubMemberRepository.lock(clubId);
    List<UUID> memberIds = requireHandled(requestRepository.takePending(clubId, ids));
    membershipService.addAll(clubId, memberIds);
    return memberIds;
  }

  /** 거절한 회원을 준다. 고른 신청이 모두 처리됐거나 취소됐으면 실패한다 */
  List<UUID> reject(UUID clubId, List<UUID> ids, String reason) {
    clubMemberRepository.lock(clubId);
    List<UUID> memberIds = requireHandled(requestRepository.reject(clubId, ids, reason == null || reason.isBlank() ? DEFAULT_REJECT_REASON : reason.strip()));
    // 거절된 뒤 다시 신청할 수 있어 key를 매번 새로 만든다. 잠금 화면에 결과가 보이지 않게 적는다
    eventPublisher.publishEvent(new GroupNotificationRequested(memberIds, NotificationKind.CLUB_JOIN_RESULT, "CLUB_JOIN_RESULT:" + UUID.randomUUID(),
        clubMemberRepository.getClubName(clubId) + " 가입 신청을 확인했어요", "눌러서 결과를 확인해 보세요.", "/clubs/join?club=" + clubId));
    return memberIds;
  }

  /** 이미 부원이거나 기다리고 있으면 그대로 둔다 */
  private ClubInvitationResponse request(UUID memberId, UUID clubId) {
    if (!clubAccess.isMember(clubId, memberId)) {
      boolean waiting = requestRepository.find(clubId, memberId).filter(it -> it.status() == ClubJoinStatus.PENDING).isPresent();
      if (!waiting) {
        if (!clubMemberRepository.isAcceptingJoinRequests(clubId)) {
          throw new CustomException(ErrorCode.CLUB_JOIN_CLOSED);
        }
        requestRepository.request(clubId, memberId);
        notifyManagers(clubId);
      }
    }
    return toInvitation(clubId, memberId);
  }

  // 동아리마다 하루 한 번만 알리도록 key에 날짜를 넣는다
  private void notifyManagers(UUID clubId) {
    eventPublisher.publishEvent(new GroupNotificationRequested(clubMemberRepository.findManagers(clubId).stream().map(Manager::memberId).toList(),
        NotificationKind.CLUB_JOIN_REQUESTED, "CLUB_JOIN_REQUESTED:" + clubId + ":" + LocalDate.now(ClubTimes.SEOUL),
        clubMemberRepository.getClubName(clubId) + "에 가입 신청이 왔어요", "신청한 학생을 확인해 보세요.", "/clubs/" + clubId + "/manage/roster"));
  }

  private ClubInvitationResponse toInvitation(UUID clubId, UUID memberId) {
    MyRequest request = requestRepository.find(clubId, memberId).orElse(null);
    boolean accepting = clubMemberRepository.isAcceptingJoinRequests(clubId);
    // 초대 링크가 없으면 때가 돼도 받지 않는다
    Instant opensAt = accepting || clubMemberRepository.findInviteCode(clubId).isEmpty() ? null : clubMemberRepository.getJoinState(clubId).changesAt();
    return new ClubInvitationResponse(clubId, clubMemberRepository.getClubName(clubId), clubImages.find(FilePurpose.CLUB_LOGO, List.of(clubId)).get(clubId),
        clubAccess.isMember(clubId, memberId), accepting, opensAt, request);
  }

  private void requireRequest(UUID clubId, UUID memberId) {
    requestRepository.find(clubId, memberId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private List<UUID> requireHandled(List<UUID> memberIds) {
    if (memberIds.isEmpty()) {
      throw new CustomException(ErrorCode.CLUB_JOIN_HANDLED);
    }
    return memberIds;
  }

  private UUID findClubId(String code) {
    return clubMemberRepository.findClubIdByInviteCode(ClubCodes.normalize(code)).orElseThrow(() -> new CustomException(ErrorCode.CLUB_INVITE_EXPIRED));
  }
}
