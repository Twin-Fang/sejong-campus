package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.response.RecruitApplicationResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitApplicationResponse.Answered;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitApplicationsResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitApplicationsResponse.Summary;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitInterviewResponse;
import com.twinfang.sejongcampus.club.application.dto.response.RecruitResultSentResponse;
import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import com.twinfang.sejongcampus.club.core.RecruitDecision;
import com.twinfang.sejongcampus.club.core.RecruitProcess;
import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubRecruitApplication;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPostRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRecruitApplicationRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRecruitInterviewRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 운영진이 지원서를 보고 합격과 불합격을 정해 결과를 보낸다. 바꾸는 일은 동아리와 글을 차례로 잠그고 한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubRecruitReviewService {

  private static final DateTimeFormatter SUBMITTED = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm").withZone(ClubTimes.SEOUL);

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubPostRepository postRepository;
  private final ClubRecruitApplicationRepository applicationRepository;
  private final ClubRecruitInterviewRepository interviewRepository;
  private final MemberRepository memberRepository;
  private final ApplicationEventPublisher eventPublisher;

  @Transactional(readOnly = true)
  public RecruitApplicationsResponse getApplications(UUID clubId, UUID postId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return getApplications(clubId, postId);
  }

  @Transactional(readOnly = true)
  public RecruitApplicationResponse getApplication(UUID clubId, UUID postId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return getApplication(clubId, postId, id);
  }

  @Transactional(readOnly = true)
  public ClubCsv download(UUID clubId, UUID postId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    return download(clubId, postId);
  }

  public void decide(UUID clubId, UUID postId, UUID id, UUID managerId, RecruitDecision decision) {
    clubAccess.requireManager(clubId, managerId);
    decide(clubId, postId, id, decision);
  }

  public void changeMemo(UUID clubId, UUID postId, UUID id, UUID managerId, String memo) {
    clubAccess.requireManager(clubId, managerId);
    changeMemo(clubId, postId, id, memo);
  }

  public RecruitResultSentResponse sendResults(UUID clubId, UUID postId, UUID managerId, String message) {
    clubAccess.requireManager(clubId, managerId);
    return sendResults(clubId, postId, message);
  }

  // 아래는 권한을 부르는 쪽이 확인한다
  RecruitApplicationsResponse getApplications(UUID clubId, UUID postId) {
    ClubPost post = find(clubId, postId);
    List<ClubRecruitApplication> applications = applicationRepository.findByPostIdOrderByCreatedAtAscId(postId);
    Map<UUID, Member> members = findMembers(applications);
    return new RecruitApplicationsResponse(postId, post.getTitle(), post.getStartsOn(), post.getStartsTime(), post.getEndsOn(), post.getEndsTime(), summarize(applications),
        applications.stream().map(it -> RecruitApplicationResponse.of(it, members.get(it.getMemberId()), null)).toList(),
        post.getProcess(), interviewRepository.findById(postId).map(RecruitInterviewResponse::from).orElse(null));
  }

  RecruitApplicationResponse getApplication(UUID clubId, UUID postId, UUID id) {
    ClubPost post = find(clubId, postId);
    ClubRecruitApplication application = findApplication(postId, id);
    return RecruitApplicationResponse.of(application, findMembers(List.of(application)).get(application.getMemberId()), toAnswered(post, application));
  }

  ClubCsv download(UUID clubId, UUID postId) {
    ClubPost post = find(clubId, postId);
    List<ClubRecruitApplication> applications = applicationRepository.findByPostIdOrderByCreatedAtAscId(postId);
    Map<UUID, Member> members = findMembers(applications);
    List<String> header = Stream.concat(Stream.of("번호", "학번", "이름", "학과", "학년", "지원한 때", "면접 시간", "결과", "결과를 보냈는지", "메모"),
        post.getApplyQuestions().stream().map(RecruitQuestion::content)).toList();
    List<List<String>> rows = IntStream.range(0, applications.size())
        .mapToObj(index -> toRow(index + 1, post, applications.get(index), members.get(applications.get(index).getMemberId()))).toList();
    return ClubCsv.of("%s_지원서_%s.csv".formatted(clubMemberRepository.getClubName(clubId), LocalDate.now(ClubTimes.SEOUL)), header, rows);
  }

  /** 지원자의 학번을 준다. decision이 null이면 정한 것을 되돌린다 */
  String decide(UUID clubId, UUID postId, UUID id, RecruitDecision decision) {
    ClubRecruitApplication application = lock(clubId, postId, id);
    if (application.isResultSent()) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_RESULT_SENT);
    }
    if (application.getWithdrawnAt() != null) {
      throw new CustomException(ErrorCode.CLUB_RECRUIT_WITHDRAWN);
    }
    application.decide(decision);
    return studentIdOf(application);
  }

  String changeMemo(UUID clubId, UUID postId, UUID id, String memo) {
    ClubRecruitApplication application = lock(clubId, postId, id);
    application.changeMemo(memo.isBlank() ? null : memo.strip());
    return studentIdOf(application);
  }

  /** 정했지만 아직 알리지 않은 사람에게만 보낸다. 합격한 사람은 부원이 된다. 두 번 눌러도 다시 보내지 않는다 */
  RecruitResultSentResponse sendResults(UUID clubId, UUID postId, String message) {
    clubMemberRepository.lock(clubId);
    ClubPost post = postRepository.findByIdAndClubId(postId, clubId).orElseThrow(this::notFound);
    List<ClubRecruitApplication> ready = applicationRepository.findByPostIdOrderByCreatedAtAscId(postId).stream().filter(this::isReady).toList();
    // 서류 결과를 보낼 차례면 합격해도 아직 부원이 아니다
    List<ClubRecruitApplication> passed = ready.stream().filter(it -> post.getProcess() == RecruitProcess.DOCUMENT_INTERVIEW
        && it.getDocumentPassedAt() == null && it.getDecision() == RecruitDecision.ACCEPTED).toList();
    List<ClubRecruitApplication> finished = ready.stream().filter(it -> !passed.contains(it)).toList();
    List<UUID> accepted = finished.stream().filter(it -> it.getDecision() == RecruitDecision.ACCEPTED).map(ClubRecruitApplication::getMemberId).toList();
    passed.forEach(it -> it.passDocument(message));
    finished.forEach(it -> it.sendResult(it.getDecision() == RecruitDecision.ACCEPTED ? message : null));
    // 부원이 됐다는 알림은 결과 알림과 겹치므로 따로 보내지 않는다
    accepted.stream().filter(memberId -> !clubAccess.isMember(clubId, memberId))
        .forEach(memberId -> clubMemberRepository.addMember(clubId, memberId));
    if (!ready.isEmpty()) {
      // 나눠 보낼 수 있어 key를 매번 새로 만든다. 잠금 화면에 합격 여부가 보이지 않게 같은 글로 알린다
      eventPublisher.publishEvent(new GroupNotificationRequested(ready.stream().map(ClubRecruitApplication::getMemberId).toList(),
          NotificationKind.CLUB_RECRUIT_RESULT, "CLUB_RECRUIT_RESULT:" + UUID.randomUUID(),
          clubMemberRepository.getClubName(clubId) + " 지원 결과가 나왔어요", "지원서를 열어 확인해 보세요.", "/clubs/" + clubId + "/recruits/" + postId));
    }
    int acceptedCount = accepted.size() + passed.size();
    return new RecruitResultSentResponse(acceptedCount, ready.size() - acceptedCount);
  }

  private ClubPost find(UUID clubId, UUID postId) {
    return postRepository.findById(postId).filter(it -> it.getClubId().equals(clubId) && it.isInApp()).orElseThrow(this::notFound);
  }

  private ClubRecruitApplication lock(UUID clubId, UUID postId, UUID id) {
    clubMemberRepository.lock(clubId);
    postRepository.findByIdAndClubId(postId, clubId).orElseThrow(this::notFound);
    return findApplication(postId, id);
  }

  private ClubRecruitApplication findApplication(UUID postId, UUID id) {
    return applicationRepository.findByIdAndPostId(id, postId).orElseThrow(this::notFound);
  }

  private Map<UUID, Member> findMembers(List<ClubRecruitApplication> applications) {
    return memberRepository.findAllById(applications.stream().map(ClubRecruitApplication::getMemberId).toList()).stream()
        .collect(Collectors.toMap(Member::getId, Function.identity()));
  }

  private String studentIdOf(ClubRecruitApplication application) {
    return memberRepository.findById(application.getMemberId()).orElseThrow(this::notFound).getStudentId();
  }

  private Summary summarize(List<ClubRecruitApplication> applications) {
    List<ClubRecruitApplication> ready = applications.stream().filter(this::isReady).toList();
    long accepted = ready.stream().filter(it -> it.getDecision() == RecruitDecision.ACCEPTED).count();
    return new Summary(applications.size(), applications.stream().filter(it -> it.isActive() && it.getDecision() == null).count(), accepted, ready.size() - accepted,
        applications.stream().filter(ClubRecruitApplication::isResultSent).count());
  }

  private boolean isReady(ClubRecruitApplication application) {
    return application.getDecision() != null && !application.isResultSent();
  }

  private List<Answered> toAnswered(ClubPost post, ClubRecruitApplication application) {
    Map<UUID, List<String>> answers = application.getAnswers().stream().collect(Collectors.toMap(RecruitAnswer::questionId, RecruitAnswer::values));
    return post.getApplyQuestions().stream().map(question -> new Answered(question, answers.getOrDefault(question.id(), List.of()))).toList();
  }

  private List<String> toRow(int number, ClubPost post, ClubRecruitApplication application, Member member) {
    String decision = application.getWithdrawnAt() != null ? "포기" : application.getDecision() == null ? "정하기 전" : application.getDecision().getLabel();
    return Stream.concat(
        Stream.of(String.valueOf(number), member.getStudentId(), member.getName(), member.getMajor(), member.getGrade(),
            SUBMITTED.format(application.getSubmittedAt()),
            application.getInterviewAt() == null ? "" : SUBMITTED.format(application.getInterviewAt()), decision, application.isResultSent() ? "보냄" : "보내기 전",
            application.getMemo()),
        toAnswered(post, application).stream().map(it -> String.join(", ", it.values()))).toList();
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
