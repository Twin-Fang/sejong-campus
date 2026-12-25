package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.RecruitApplicationRequest;
import com.twinfang.sejongcampus.club.application.dto.response.MyRecruitResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitFormResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitFormResponse.Applicant;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitFormResponse.MyApplication;
import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.core.RecruitQuestionKind;
import com.twinfang.sejongcampus.club.core.RecruitStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubRecruitApplication;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.Manager;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPostRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRecruitApplicationRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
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
  private final MemberRepository memberRepository;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public List<MyRecruitResponse> getMine(UUID memberId) {
    return applicationRepository.findByMemberIdOrderByCreatedAtDescId(memberId).stream().map(application -> {
      ClubPost post = postRepository.findWithDeleted(application.getPostId()).orElseThrow(this::notFound);
      return new MyRecruitResponse(application.getId(), post.getClubId(), clubMemberRepository.getClubName(post.getClubId()), post.getId(),
          post.getTitle(), post.getEndsOn(), statusOf(post), application.getSubmittedAt(), application.getSentResult(),
          application.getResultSentAt());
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
    RecruitStatus status = statusOf(post);
    boolean open = visible && status == RecruitStatus.OPEN;
    boolean joined = clubAccess.isMember(clubId, memberId);
    Member member = memberRepository.findById(memberId).orElseThrow(this::notFound);
    return new RecruitFormResponse(clubId, clubMemberRepository.getClubName(clubId), postId, post.getTitle(), post.getStartsOn(), post.getEndsOn(),
        status, post.getApplyQuestions(), new Applicant(member.getStudentId(), member.getName(), member.getMajor(), member.getGrade()), joined,
        open && !joined && application.isEmpty(),
        application.map(it -> new MyApplication(it.getId(), it.getAnswers(), it.getSubmittedAt(), it.getSentResult(), it.getResultSentAt(),
            open && !it.isResultSent(), status != RecruitStatus.CLOSED && !it.isResultSent())).orElse(null));
  }

  public UUID apply(UUID clubId, UUID postId, UUID memberId, RecruitApplicationRequest request) {
    ClubPost post = lockOpen(clubId, postId);
    if (clubAccess.isMember(clubId, memberId)) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_JOINED);
    }
    if (applicationRepository.findByPostIdAndMemberId(postId, memberId).isPresent()) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_APPLIED);
    }
    UUID id = applicationRepository.save(new ClubRecruitApplication(postId, memberId, check(post, request))).getId();
    // 글마다 하루 한 번만 알리도록 key에 날짜를 넣는다
    eventPublisher.publishEvent(new GroupNotificationRequested(clubMemberRepository.findManagers(clubId).stream().map(Manager::memberId).toList(),
        NotificationKind.CLUB_RECRUIT_APPLIED, "CLUB_RECRUIT_APPLIED:" + postId + ":" + LocalDate.now(ClubTimes.SEOUL),
        clubMemberRepository.getClubName(clubId) + "에 새 지원서가 왔어요", post.getTitle(), "/clubs/" + clubId + "/manage/recruits/" + postId));
    return id;
  }

  public void edit(UUID clubId, UUID postId, UUID memberId, RecruitApplicationRequest request) {
    ClubPost post = lockOpen(clubId, postId);
    findUnsent(postId, memberId).submit(check(post, request));
  }

  /** 관리자가 숨긴 글이어도 마감 전이면 취소할 수 있다 */
  public void cancel(UUID clubId, UUID postId, UUID memberId) {
    ClubPost post = lock(clubId, postId);
    ClubRecruitApplication application = findUnsent(postId, memberId);
    if (statusOf(post) == RecruitStatus.CLOSED) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_NOT_OPEN);
    }
    applicationRepository.delete(application);
  }

  private ClubPost lockOpen(UUID clubId, UUID postId) {
    ClubPost post = lock(clubId, postId);
    if (post.getHiddenAt() != null) {
      throw notFound();
    }
    if (statusOf(post) != RecruitStatus.OPEN) {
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
    return application;
  }

  /** 질문에 맞는 답인지 확인하고, 저장할 답을 질문 순서로 준다 */
  private List<RecruitAnswer> check(ClubPost post, RecruitApplicationRequest request) {
    Map<UUID, RecruitAnswer> answers = request.toAnswers().stream()
        .collect(Collectors.toMap(RecruitAnswer::questionId, Function.identity(), (first, second) -> second));
    List<RecruitQuestion> questions = post.getApplyQuestions();
    if (!questions.stream().map(RecruitQuestion::id).toList().containsAll(answers.keySet())) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_CHANGED);
    }
    questions.forEach(question -> check(question, answers.get(question.id())));
    return questions.stream().map(RecruitQuestion::id).filter(answers::containsKey).map(answers::get).toList();
  }

  private void check(RecruitQuestion question, RecruitAnswer answer) {
    if (answer == null) {
      if (question.required()) {
        throw invalid(question, "에 꼭 답해 주세요.");
      }
      return;
    }
    if (question.kind() != RecruitQuestionKind.MULTIPLE_CHOICE && answer.values().size() > 1) {
      throw invalid(question, "은 답을 하나만 보내 주세요.");
    }
    if (question.kind().isChoice() ? !question.options().containsAll(answer.values())
        : answer.values().getFirst().length() > question.kind().getMaxLength()) {
      throw invalid(question, question.kind().isChoice() ? "은 보기에서 골라 주세요." : "은 %,d자까지 쓸 수 있어요.".formatted(question.kind().getMaxLength()));
    }
  }

  private CustomException invalid(RecruitQuestion question, String message) {
    return new CustomException(ErrorCode.INVALID_REQUEST, "'%s' 질문%s".formatted(question.content(), message));
  }

  private RecruitStatus statusOf(ClubPost post) {
    return RecruitStatus.of(post.getStartsOn(), post.getEndsOn(), LocalDate.now(ClubTimes.SEOUL));
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
