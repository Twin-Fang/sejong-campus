package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.club.application.dto.request.ClubApplicationStatusRequest;
import com.twinfang.sejongcampus.club.application.dto.request.ClubBasicsRequest;
import com.twinfang.sejongcampus.club.application.dto.response.AdminClubResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubMemberAddedResponse;
import com.twinfang.sejongcampus.club.application.dto.response.MemberClubsResponse;
import com.twinfang.sejongcampus.club.core.ClubApplicationStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.Club;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubApplication;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubApplicationRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.PendingApplication;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPostRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AdminClubService {

  private final ClubRepository clubRepository;
  private final ClubPostRepository postRepository;
  private final ClubApplicationRepository applicationRepository;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubService clubService;
  private final ApplicationEventPublisher eventPublisher;
  private final ClubMembershipService membershipService;
  private final ClubJoinSwitch joinSwitch;
  private final ClubManagerService clubManagerService;
  private final MemberRepository memberRepository;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public AdminClubResponse getClub(UUID id) {
    return new AdminClubResponse(clubService.getClubWithHidden(id), clubMemberRepository.findManagers(id),
        clubMemberRepository.findMembers(id), clubService.getDeletedPosts(id));
  }

  public AdminClubResponse create(ClubBasicsRequest request, String adminName) {
    requireNewName(request.name(), null);
    adminActionRepository.insert(adminName, AdminActionType.CLUB_CREATE, request.name());
    return getClub(clubRepository.saveAndFlush(new Club(request)).getId());
  }

  public AdminClubResponse update(UUID id, ClubBasicsRequest request, String adminName) {
    requireNewName(request.name(), id);
    clubRepository.findById(id).orElseThrow(this::notFound).changeBasics(request);
    adminActionRepository.insert(adminName, AdminActionType.CLUB_UPDATE, request.name());
    return getClub(id);
  }

  @Transactional(readOnly = true)
  public List<PendingApplication> getPending() {
    return clubMemberRepository.findPending();
  }

  public void handle(UUID applicationId, ClubApplicationStatusRequest request, String adminName) {
    ClubApplication application = applicationRepository.findForUpdateById(applicationId).orElseThrow(this::notFound);
    if (application.getStatus() != ClubApplicationStatus.PENDING) {
      throw new CustomException(ErrorCode.CLUB_APPLICATION_HANDLED);
    }
    if (request.status() == ClubApplicationStatus.APPROVED) {
      application.approve(request.grade(), adminName);
      clubManagerService.approve(application.getClubId(), application.getMemberId(), request.grade());
    } else {
      application.reject(request.rejectReason(), adminName);
    }
    adminActionRepository.insert(adminName, AdminActionType.valueOf("CLUB_APPLICATION_" + request.status()),
        studentId(application.getMemberId()), clubName(application.getClubId()) + " · " + application.getRole());
    eventPublisher.publishEvent(toNotification(application));
  }

  public void removeManager(UUID clubId, UUID memberId, String adminName) {
    clubManagerService.remove(clubId, memberId);
    adminActionRepository.insert(adminName, AdminActionType.CLUB_MANAGER_REMOVE, studentId(memberId), clubName(clubId));
  }

  @Transactional(readOnly = true)
  public MemberClubsResponse getClubsOf(UUID memberId) {
    return new MemberClubsResponse(clubMemberRepository.findJoined(memberId), clubMemberRepository.findManaged(memberId));
  }

  public ClubMemberAddedResponse addMembers(UUID clubId, List<String> studentIds, String adminName) {
    String clubName = clubName(clubId);
    ClubMemberAddedResponse result = membershipService.add(clubId, studentIds);
    result.added().forEach(studentId -> adminActionRepository.insert(adminName, AdminActionType.CLUB_MEMBER_ADD, studentId, clubName));
    return result;
  }

  public void removeMember(UUID clubId, UUID memberId, String adminName) {
    String clubName = clubName(clubId);
    String studentId = studentId(memberId);
    if (!membershipService.remove(clubId, memberId)) {
      throw notFound();
    }
    adminActionRepository.insert(adminName, AdminActionType.CLUB_MEMBER_REMOVE, studentId, clubName);
  }

  public void changeHidden(UUID postId, boolean hidden, String adminName) {
    ClubPost post = postRepository.findById(postId).orElseThrow(this::notFound);
    clubMemberRepository.lock(post.getClubId());
    if (hidden) {
      joinSwitch.leave(post);
    } else {
      joinSwitch.comeBack(post);
    }
    post.changeHidden(hidden, adminName);
    adminActionRepository.insert(adminName, hidden ? AdminActionType.CLUB_POST_HIDE : AdminActionType.CLUB_POST_RESTORE,
        post.getMemberId() == null ? "" : studentId(post.getMemberId()), clubName(post.getClubId()) + " · " + post.getTitle());
  }

  private NotificationRequested toNotification(ClubApplication application) {
    boolean approved = application.getStatus() == ClubApplicationStatus.APPROVED;
    String clubName = clubName(application.getClubId());
    return new NotificationRequested(application.getMemberId(), NotificationKind.CLUB_APPLICATION, "CLUB_APPLICATION:" + application.getId(),
        approved ? "%s %s이 됐어요".formatted(clubName, application.getRole()) : clubName + " 운영진 신청을 돌려보냈어요",
        approved ? "이제 소개를 고치고 모집 글을 올릴 수 있어요." : application.getRejectReason(), "/clubs/mine");
  }

  private String clubName(UUID clubId) {
    return clubRepository.findById(clubId).orElseThrow(this::notFound).getName();
  }

  private String studentId(UUID memberId) {
    return memberRepository.findById(memberId).orElseThrow(this::notFound).getStudentId();
  }

  private void requireNewName(String name, UUID id) {
    if (clubRepository.findByName(name).filter(club -> !club.getId().equals(id)).isPresent()) {
      throw new CustomException(ErrorCode.CLUB_NAME_TAKEN);
    }
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
