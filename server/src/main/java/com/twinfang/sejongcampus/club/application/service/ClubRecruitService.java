package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.RecruitApplicationRequest;
import com.twinfang.sejongcampus.club.application.dto.response.InterviewStateResponse;
import com.twinfang.sejongcampus.club.application.dto.response.MyRecruitResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitInterviewResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitFormResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitFormResponse.Applicant;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitFormResponse.MyApplication;
import com.twinfang.sejongcampus.club.core.RecruitStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubRecruitApplication;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.Manager;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPostRepository;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubRecruitInterview;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRecruitApplicationRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRecruitInterviewRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 학생이 세종캠퍼스로 내는 지원서. 내고 고치고 취소하는 일은 동아리와 글을 차례로 잠그고 한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubRecruitService {

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubPostRepository postRepository;
  private final ClubRecruitApplicationRepository applicationRepository;
  private final ClubRecruitInterviewRepository interviewRepository;
  private final MemberRepository memberRepository;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public List<MyRecruitResponse> getMine(UUID memberId) {
    return applicationRepository.findByMemberIdOrderByCreatedAtDescId(memberId).stream().map(application -> {
      ClubPost post = postRepository.findWithDeleted(application.getPostId()).orElseThrow(this::notFound);
      return new MyRecruitResponse(application.getId(), post.getClubId(), clubMemberRepository.getClubName(post.getClubId()), post.getId(),
          post.getTitle(), post.getEndsOn(), post.getEndsTime(), post.getRecruitStatus(), application.getSubmittedAt(), application.getSentResult(),
          application.getResultSentAt(), application.getDocumentPassedAt() != null, application.getWithdrawnAt() != null,
          isAnswerNeeded(post, application), application.getInterviewSentAt() == null ? null : application.getInterviewAt());
    }).toList();
  }

  /** 지원한 학생은 글을 숨기거나 지운 뒤에도 자기 지원서를 본다 */
  @Transactional(readOnly = true)
  public RecruitFormResponse getForm(UUID clubId, UUID postId, UUID memberId) {
    ClubPost post = postRepository.findWithDeleted(postId).filter(it -> it.getClubId().equals(clubId) && it.isInApp()).orElseThrow(this::notFound);
    Optional<ClubRecruitApplication> application = applicationRepository.findByPostIdAndMemberId(postId, memberId);
    boolean visible = post.getHiddenAt() == null && post.getDeletedAt() == null;
    if (!visible && application.isEmpty()) {
      throw notFound();
    }
    RecruitStatus status = post.getRecruitStatus();
    boolean open = visible && status == RecruitStatus.OPEN;
    boolean joined = clubAccess.isMember(clubId, memberId);
    Member member = memberRepository.findById(memberId).orElseThrow(this::notFound);
    return new RecruitFormResponse(clubId, clubMemberRepository.getClubName(clubId), postId, post.getTitle(), post.getStartsOn(), post.getStartsTime(),
        post.getEndsOn(), post.getEndsTime(), status, post.getApplyQuestions(), new Applicant(member.getStudentId(), member.getName(), member.getMajor(), member.getGrade()), joined,
        open && !joined && application.isEmpty(),
        application.map(it -> new MyApplication(it.getId(), it.getAnswers(), it.getSubmittedAt(), it.getSentResult(), it.getResultSentAt(),
            open && it.isActive() && !isSelecting(it), canCancel(post, it), it.getDocumentPassedAt() != null, it.getWithdrawnAt() != null,
            it.isActive() && !canCancel(post, it), it.getResultMessage(), InterviewStateResponse.of(it, true),
            it.isInterviewee(post.getProcess()) ? interviewRepository.findById(postId).map(RecruitInterviewResponse::from).orElse(null) : null)).orElse(null),
        post.getProcess());
  }

  public UUID apply(UUID clubId, UUID postId, UUID memberId, RecruitApplicationRequest request) {
    ClubPost post = lockOpen(clubId, postId);
    if (clubAccess.isMember(clubId, memberId)) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_JOINED);
    }
    if (applicationRepository.findByPostIdAndMemberId(postId, memberId).isPresent()) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_APPLIED);
    }
    UUID id = applicationRepository.save(new ClubRecruitApplication(postId, memberId, RecruitAnswers.check(post.getApplyQuestions(), request.toAnswers()))).getId();
    // 글마다 하루 한 번만 알리도록 key에 날짜를 넣는다
    eventPublisher.publishEvent(new GroupNotificationRequested(clubMemberRepository.findManagers(clubId).stream().map(Manager::memberId).toList(),
        NotificationKind.CLUB_RECRUIT_APPLIED, "CLUB_RECRUIT_APPLIED:" + postId + ":" + LocalDate.now(ClubTimes.SEOUL),
        clubMemberRepository.getClubName(clubId) + "에 새 지원서가 왔어요", post.getTitle(), "/clubs/" + clubId + "/manage/recruits/" + postId));
    return id;
  }

  public void edit(UUID clubId, UUID postId, UUID memberId, RecruitApplicationRequest request) {
    ClubPost post = lockOpen(clubId, postId);
    ClubRecruitApplication application = findUnsent(postId, memberId);
    if (isSelecting(application)) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_NOT_OPEN);
    }
    application.submit(RecruitAnswers.check(post.getApplyQuestions(), request.toAnswers()));
  }

  /** 관리자가 숨긴 글이어도 마감 전이면 취소할 수 있다 */
  public void cancel(UUID clubId, UUID postId, UUID memberId) {
    ClubPost post = lock(clubId, postId);
    ClubRecruitApplication application = findUnsent(postId, memberId);
    if (!canCancel(post, application)) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_NOT_OPEN);
    }
    applicationRepository.delete(application);
  }

  /** 모집이 끝났거나 뽑기 시작한 뒤에 그만둔다. 지원서는 운영진이 알 수 있게 남긴다 */
  public void withdraw(UUID clubId, UUID postId, UUID memberId) {
    ClubPost post = lock(clubId, postId);
    ClubRecruitApplication application = findUnsent(postId, memberId);
    boolean scheduled = application.getInterviewAt() != null;
    application.withdraw();
    String name = memberRepository.findById(memberId).orElseThrow(this::notFound).getName();
    eventPublisher.publishEvent(new GroupNotificationRequested(clubMemberRepository.findManagers(clubId).stream().map(Manager::memberId).toList(),
        NotificationKind.CLUB_RECRUIT_APPLIED, "CLUB_RECRUIT_WITHDRAWN:" + application.getId(), name + " 학생이 지원을 포기했어요",
        scheduled ? "비게 된 면접 시간을 확인해 보세요." : post.getTitle(), "/clubs/" + clubId + "/manage/recruits/" + postId));
  }

  private boolean isAnswerNeeded(ClubPost post, ClubRecruitApplication application) {
    return application.isInterviewee(post.getProcess()) && application.getAvailableSlots() == null && application.getInterviewSentAt() == null
        && interviewRepository.findById(post.getId()).filter(ClubRecruitInterview::isAnswerOpen).isPresent();
  }

  private boolean canCancel(ClubPost post, ClubRecruitApplication application) {
    return post.getRecruitStatus() != RecruitStatus.CLOSED && application.isActive() && !isSelecting(application);
  }

  /** 서류에 합격했거나 면접 시간을 정하고 있는지. 그 뒤로는 고치거나 취소하지 않고 포기한다 */
  private boolean isSelecting(ClubRecruitApplication application) {
    return application.getDocumentPassedAt() != null || application.getAvailableSlots() != null || application.getInterviewAt() != null;
  }

  private ClubPost lockOpen(UUID clubId, UUID postId) {
    ClubPost post = lock(clubId, postId);
    if (post.getHiddenAt() != null) {
      throw notFound();
    }
    if (post.getRecruitStatus() != RecruitStatus.OPEN) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_NOT_OPEN);
    }
    return post;
  }

  private ClubPost lock(UUID clubId, UUID postId) {
    clubMemberRepository.lock(clubId);
    return postRepository.findByIdAndClubId(postId, clubId).filter(ClubPost::isInApp).orElseThrow(this::notFound);
  }

  private ClubRecruitApplication findUnsent(UUID postId, UUID memberId) {
    ClubRecruitApplication application = applicationRepository.findByPostIdAndMemberId(postId, memberId).orElseThrow(this::notFound);
    if (application.isResultSent()) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_RESULT_SENT);
    }
    if (application.getWithdrawnAt() != null) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_WITHDRAWN);
    }
    return application;
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
