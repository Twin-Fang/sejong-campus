package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.club.application.dto.request.ClubPostRequest;
import com.twinfang.sejongcampus.club.application.dto.request.RecruitInterviewRequest;
import com.twinfang.sejongcampus.club.application.dto.response.ClubResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitApplicationResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitApplicationsResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitResultSentResponse;
import com.twinfang.sejongcampus.club.application.service.ClubAccess.Viewer;
import com.twinfang.sejongcampus.club.core.RecruitDecision;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPostRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.time.Instant;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 운영진이 하는 모집 글과 지원서의 일을 관리자가 모든 동아리에서 하고 기록을 남긴다 */
@Service
@RequiredArgsConstructor
@Transactional
public class AdminClubRecruitService {

  private final MyClubService myClubService;
  private final ClubRecruitReviewService reviewService;
  private final ClubInterviewService interviewService;
  private final ClubPostRepository postRepository;
  private final ClubRepository clubRepository;
  private final AdminActionRepository adminActionRepository;

  public ClubResponse createPost(UUID clubId, ClubPostRequest request, String adminName) {
    adminActionRepository.insert(adminName, AdminActionType.CLUB_POST_CREATE, clubName(clubId) + " · " + request.title());
    return myClubService.createPost(clubId, Viewer.ADMIN, request);
  }

  public ClubResponse updatePost(UUID clubId, UUID postId, ClubPostRequest request, String adminName) {
    record(adminName, AdminActionType.CLUB_POST_UPDATE, "", clubId, postId);
    return myClubService.updatePost(clubId, postId, Viewer.ADMIN, request);
  }

  public void deletePost(UUID clubId, UUID postId, String adminName) {
    record(adminName, AdminActionType.CLUB_POST_DELETE, "", clubId, postId);
    myClubService.deletePost(clubId, postId);
  }

  @Transactional(readOnly = true)
  public RecruitApplicationsResponse getApplications(UUID clubId, UUID postId) {
    return reviewService.getApplications(clubId, postId);
  }

  /** 지원서의 답은 개인정보라 본 것도 남긴다 */
  public RecruitApplicationResponse getApplication(UUID clubId, UUID postId, UUID id, String adminName) {
    RecruitApplicationResponse application = reviewService.getApplication(clubId, postId, id);
    record(adminName, AdminActionType.CLUB_RECRUIT_VIEW, application.studentId(), clubId, postId);
    return application;
  }

  public ClubCsv download(UUID clubId, UUID postId, String adminName) {
    record(adminName, AdminActionType.CLUB_RECRUIT_DOWNLOAD, "", clubId, postId);
    return reviewService.download(clubId, postId);
  }

  public void decide(UUID clubId, UUID postId, UUID id, RecruitDecision decision, String adminName) {
    String studentId = reviewService.decide(clubId, postId, id, decision);
    adminActionRepository.insert(adminName, AdminActionType.CLUB_RECRUIT_DECIDE, studentId,
        describe(clubId, postId) + " · " + (decision == null ? "되돌림" : decision.getLabel()));
  }

  public void changeMemo(UUID clubId, UUID postId, UUID id, String memo, String adminName) {
    record(adminName, AdminActionType.CLUB_RECRUIT_MEMO, reviewService.changeMemo(clubId, postId, id, memo), clubId, postId);
  }

  public RecruitResultSentResponse sendResults(UUID clubId, UUID postId, String message, String adminName) {
    record(adminName, AdminActionType.CLUB_RECRUIT_SEND, "", clubId, postId);
    return reviewService.sendResults(clubId, postId, message);
  }

  public void openInterview(UUID clubId, UUID postId, RecruitInterviewRequest request, String adminName) {
    record(adminName, AdminActionType.CLUB_INTERVIEW_OPEN, "", clubId, postId);
    interviewService.open(clubId, postId, request);
  }

  public void remindInterview(UUID clubId, UUID postId, String adminName) {
    record(adminName, AdminActionType.CLUB_INTERVIEW_REMIND, "", clubId, postId);
    interviewService.remind(clubId, postId);
  }

  public void planInterview(UUID clubId, UUID postId, String adminName) {
    record(adminName, AdminActionType.CLUB_INTERVIEW_PLAN, "", clubId, postId);
    interviewService.plan(clubId, postId);
  }

  public void moveInterview(UUID clubId, UUID postId, UUID id, Instant at, String adminName) {
    record(adminName, AdminActionType.CLUB_INTERVIEW_MOVE, interviewService.move(clubId, postId, id, at), clubId, postId);
  }

  public void keepInterview(UUID clubId, UUID postId, UUID id, String adminName) {
    record(adminName, AdminActionType.CLUB_INTERVIEW_KEEP, interviewService.keep(clubId, postId, id), clubId, postId);
  }

  public void confirmInterview(UUID clubId, UUID postId, String adminName) {
    record(adminName, AdminActionType.CLUB_INTERVIEW_CONFIRM, "", clubId, postId);
    interviewService.confirm(clubId, postId);
  }

  private void record(String adminName, AdminActionType type, String studentId, UUID clubId, UUID postId) {
    adminActionRepository.insert(adminName, type, studentId, describe(clubId, postId));
  }

  private String describe(UUID clubId, UUID postId) {
    return clubName(clubId) + " · " + postRepository.findById(postId).map(ClubPost::getTitle).orElseThrow(this::notFound);
  }

  private String clubName(UUID clubId) {
    return clubRepository.findById(clubId).orElseThrow(this::notFound).getName();
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
