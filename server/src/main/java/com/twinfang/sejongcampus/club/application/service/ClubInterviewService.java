package com.twinfang.sejongcampus.club.application.service;

import com.twinfang.sejongcampus.club.application.dto.request.InterviewAvailabilityRequest;
import com.twinfang.sejongcampus.club.application.dto.request.RecruitInterviewRequest;
import com.twinfang.sejongcampus.club.core.InterviewPlanner;
import com.twinfang.sejongcampus.club.core.RecruitProcess;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubPost;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubRecruitApplication;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubRecruitInterview;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.Manager;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubPostRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRecruitApplicationRepository;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubRecruitInterviewRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notification.application.service.GroupNotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 동아리 면접 시간을 열고, 지원자의 답을 모아 시간표를 짜고 알린다. 바꾸는 일은 동아리를 잠그고 한다 */
@Service
@RequiredArgsConstructor
@Transactional
public class ClubInterviewService {

  private final ClubAccess clubAccess;
  private final ClubMemberRepository clubMemberRepository;
  private final ClubPostRepository postRepository;
  private final ClubRecruitApplicationRepository applicationRepository;
  private final ClubRecruitInterviewRepository interviewRepository;
  private final MemberRepository memberRepository;
  private final ApplicationEventPublisher eventPublisher;

  public void open(UUID clubId, UUID postId, UUID managerId, RecruitInterviewRequest request) {
    clubAccess.requireManager(clubId, managerId);
    open(clubId, postId, request);
  }

  public void remind(UUID clubId, UUID postId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    remind(clubId, postId);
  }

  public void plan(UUID clubId, UUID postId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    plan(clubId, postId);
  }

  public void move(UUID clubId, UUID postId, UUID id, UUID managerId, Instant at) {
    clubAccess.requireManager(clubId, managerId);
    move(clubId, postId, id, at);
  }

  public void keep(UUID clubId, UUID postId, UUID id, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    keep(clubId, postId, id);
  }

  public void confirm(UUID clubId, UUID postId, UUID managerId) {
    clubAccess.requireManager(clubId, managerId);
    confirm(clubId, postId);
  }

  /** 면접할 수 있는 시간을 알린다. 마감 전이고 시간이 정해지기 전이면 고칠 수 있다 */
  public void answer(UUID clubId, UUID postId, UUID memberId, InterviewAvailabilityRequest request) {
    ClubPost post = lock(clubId, postId);
    ClubRecruitApplication application = findMine(post, memberId);
    ClubRecruitInterview interview = findInterview(postId);
    if (application.getInterviewSentAt() != null) {
      throw new CustomException(ErrorCode.CLUB_INTERVIEW_SENT);
    }
    if (!interview.isAnswerOpen()) {
      throw new CustomException(ErrorCode.CLUB_INTERVIEW_CLOSED);
    }
    List<Instant> slots = request.slots().stream().distinct().sorted().toList();
    if (!interview.getSlots().containsAll(slots)) {
      throw new CustomException(ErrorCode.CLUB_INTERVIEW_CHANGED);
    }
    application.answer(slots, request.note());
    // 운영진이 짜 둔 시간이 더는 맞지 않으면 비운다
    if (!slots.contains(application.getInterviewAt())) {
      application.planInterview(null);
    }
  }

  public void askChange(UUID clubId, UUID postId, UUID memberId, String reason) {
    ClubPost post = lock(clubId, postId);
    ClubRecruitApplication application = findMine(post, memberId);
    if (application.getInterviewSentAt() == null) {
      throw new CustomException(ErrorCode.CLUB_INTERVIEW_NOT_READY);
    }
    application.askChange(reason.strip());
    String name = memberRepository.findById(memberId).orElseThrow(this::notFound).getName();
    eventPublisher.publishEvent(new GroupNotificationRequested(clubMemberRepository.findManagers(clubId).stream().map(Manager::memberId).toList(),
        NotificationKind.CLUB_INTERVIEW, "CLUB_INTERVIEW_CHANGE:" + UUID.randomUUID(), name + " 학생이 면접 시간을 바꿔 달라고 했어요",
        "그대로 둘지 옮길지 정해 주세요.", "/clubs/" + clubId + "/manage/recruits/" + postId));
  }

  // 아래는 권한을 부르는 쪽이 확인한다
  /** 면접 시간을 열거나 고친다. 시간이 바뀌면 이미 고른 시간 가운데 남은 것만 두고 다시 묻는다 */
  void open(UUID clubId, UUID postId, RecruitInterviewRequest request) {
    ClubPost post = lock(clubId, postId);
    if (post.getProcess() == RecruitProcess.DOCUMENT) {
      throw new CustomException(ErrorCode.CLUB_INTERVIEW_UNUSED);
    }
    List<ClubRecruitApplication> interviewees = findInterviewees(post);
    Optional<ClubRecruitInterview> opened = interviewRepository.findById(postId);
    ClubTimes.requireUpcoming(request.answerUntil(), opened.map(ClubRecruitInterview::getAnswerUntil).orElse(null));
    if (opened.isEmpty()) {
      interviewRepository.save(new ClubRecruitInterview(postId, request));
      ask(post, interviewees, "CLUB_INTERVIEW_OPEN:" + postId);
      return;
    }
    ClubRecruitInterview interview = opened.get();
    List<Instant> slots = RecruitInterviewRequest.slotsOf(request.windows(), request.minutes());
    boolean slotsChanged = !slots.equals(interview.getSlots());
    boolean placeChanged = !interview.getPlace().equals(request.place());
    List<ClubRecruitApplication> sent = interviewees.stream().filter(it -> it.getInterviewSentAt() != null).toList();
    if ((slotsChanged || request.capacity() != interview.getCapacity()) && !sent.isEmpty()) {
      throw new CustomException(ErrorCode.CLUB_INTERVIEW_FIXED);
    }
    interview.update(request);
    if (slotsChanged) {
      interviewees.forEach(it -> keepAvailable(it, slots));
      ask(post, interviewees, "CLUB_INTERVIEW_OPEN:" + UUID.randomUUID());
    }
    if (placeChanged) {
      notify(post, sent, "CLUB_INTERVIEW_PLACE:" + UUID.randomUUID(), "면접 장소가 바뀌었어요", "바뀐 장소를 확인해 보세요.");
    }
  }

  /** 답하지 않은 학생에게 하루에 한 번 다시 묻는다 */
  void remind(UUID clubId, UUID postId) {
    ClubPost post = lock(clubId, postId);
    if (!findInterview(postId).isAnswerOpen()) {
      throw new CustomException(ErrorCode.CLUB_INTERVIEW_CLOSED);
    }
    remindUnanswered(post);
  }

  /** 아직 알리지 않은 사람의 시간표를 새로 짠다 */
  void plan(UUID clubId, UUID postId) {
    ClubPost post = lock(clubId, postId);
    ClubRecruitInterview interview = findInterview(postId);
    List<ClubRecruitApplication> open = findInterviewees(post).stream().filter(it -> it.getInterviewSentAt() == null).toList();
    open.forEach(it -> it.planInterview(null));
    Map<Instant, Integer> seats = interview.getSlots().stream().filter(it -> it.isAfter(Instant.now()))
        .collect(Collectors.toMap(Function.identity(), slot -> interview.getCapacity() - countSeated(postId, slot, null)));
    Map<UUID, Instant> plan = InterviewPlanner.plan(open.stream().filter(it -> it.getAvailableSlots() != null)
        .collect(Collectors.toMap(ClubRecruitApplication::getId, ClubRecruitApplication::getAvailableSlots)), seats);
    open.forEach(it -> it.planInterview(plan.get(it.getId())));
  }

  /** 한 명의 시간을 정하거나 옮긴다. 이미 알린 학생이면 바로 다시 알린다. 지원자의 학번을 준다 */
  String move(UUID clubId, UUID postId, UUID id, Instant at) {
    ClubPost post = lock(clubId, postId);
    ClubRecruitInterview interview = findInterview(postId);
    ClubRecruitApplication application = findInterviewee(post, id);
    boolean sent = application.getInterviewSentAt() != null;
    if (at == null ? sent : !interview.getSlots().contains(at)) {
      throw new CustomException(ErrorCode.CLUB_INTERVIEW_CHANGED);
    }
    if (at != null && countSeated(postId, at, id) >= interview.getCapacity()) {
      throw new CustomException(ErrorCode.CLUB_INTERVIEW_FULL);
    }
    boolean moved = at != null && !at.equals(application.getInterviewAt());
    application.planInterview(at);
    if (sent && moved) {
      application.sendInterview();
      notifyTime(post, List.of(application), "면접 시간이 바뀌었어요");
    }
    return studentIdOf(application);
  }

  /** 바꿔 달라는 요청을 받지 않고 정한 시간을 그대로 둔다 */
  String keep(UUID clubId, UUID postId, UUID id) {
    ClubPost post = lock(clubId, postId);
    ClubRecruitApplication application = findInterviewee(post, id);
    if (!application.isChangeWaiting()) {
      throw new CustomException(ErrorCode.CLUB_INTERVIEW_NOT_READY);
    }
    application.keepInterview();
    notifyTime(post, List.of(application), "면접 시간을 그대로 두기로 했어요");
    return studentIdOf(application);
  }

  /** 시간을 정한 학생에게만 알린다. 두 번 눌러도 다시 보내지 않는다 */
  void confirm(UUID clubId, UUID postId) {
    ClubPost post = lock(clubId, postId);
    findInterview(postId);
    List<ClubRecruitApplication> ready = findInterviewees(post).stream()
        .filter(it -> it.getInterviewAt() != null && it.getInterviewSentAt() == null).toList();
    ready.forEach(ClubRecruitApplication::sendInterview);
    notifyTime(post, ready, "면접 시간이 정해졌어요");
  }

  /** 내일 면접하는 학생과, 내일까지 답해야 하는데 아직 답하지 않은 학생에게 알린다. key가 같아 여러 번 돌아도 한 번만 간다 */
  @Scheduled(cron = "${app.club.interview-cron:0 0/10 19 * * *}", zone = "Asia/Seoul")
  public void notifyTomorrow() {
    LocalDate tomorrow = LocalDate.now(ClubTimes.SEOUL).plusDays(1);
    Instant from = tomorrow.atStartOfDay(ClubTimes.SEOUL).toInstant(), to = tomorrow.plusDays(1).atStartOfDay(ClubTimes.SEOUL).toInstant();
    applicationRepository.findByInterviewAtGreaterThanEqualAndInterviewAtLessThanAndInterviewSentAtIsNotNullAndResultSentAtIsNull(from, to)
        .forEach(it -> postRepository.findById(it.getPostId()).ifPresent(post -> notify(post, List.of(it),
            "CLUB_INTERVIEW_TOMORROW:" + it.getId() + ":" + it.getInterviewAt(), "면접이 내일이에요", describe(it))));
    interviewRepository.findByAnswerUntilGreaterThanEqualAndAnswerUntilLessThan(from, to)
        .forEach(it -> postRepository.findById(it.getPostId()).ifPresent(this::remindUnanswered));
  }

  private void remindUnanswered(ClubPost post) {
    ask(post, findInterviewees(post).stream().filter(it -> it.getAvailableSlots() == null && it.getInterviewSentAt() == null).toList(),
        "CLUB_INTERVIEW_REMIND:" + post.getId() + ":" + LocalDate.now(ClubTimes.SEOUL));
  }

  private void keepAvailable(ClubRecruitApplication application, List<Instant> slots) {
    application.planInterview(null);
    if (application.getAvailableSlots() != null) {
      List<Instant> left = application.getAvailableSlots().stream().filter(slots::contains).toList();
      application.answer(left.isEmpty() ? null : left, null);
    }
  }

  private void ask(ClubPost post, List<ClubRecruitApplication> applications, String key) {
    notify(post, applications, key, "면접할 수 있는 시간을 골라 주세요", "되는 시간을 모두 고르면 동아리가 시간을 정해요.");
  }

  private void notifyTime(ClubPost post, List<ClubRecruitApplication> applications, String title) {
    applications.forEach(it -> notify(post, List.of(it), "CLUB_INTERVIEW_TIME:" + UUID.randomUUID(), title, describe(it)));
  }

  private String describe(ClubRecruitApplication application) {
    return ClubTimes.format(application.getInterviewAt()) + " · " + findInterview(application.getPostId()).getPlace();
  }

  private void notify(ClubPost post, Collection<ClubRecruitApplication> applications, String key, String title, String body) {
    if (!applications.isEmpty()) {
      eventPublisher.publishEvent(new GroupNotificationRequested(applications.stream().map(ClubRecruitApplication::getMemberId).toList(),
          NotificationKind.CLUB_INTERVIEW, key, clubMemberRepository.getClubName(post.getClubId()) + " " + title, body,
          "/clubs/" + post.getClubId() + "/recruits/" + post.getId()));
    }
  }

  /** 이 시간에 이미 정한 사람 수. 결과를 받은 학생의 자리도 센다 */
  private int countSeated(UUID postId, Instant slot, UUID except) {
    return (int) applicationRepository.findByPostIdOrderByCreatedAtAscId(postId).stream()
        .filter(it -> slot.equals(it.getInterviewAt()) && !it.getId().equals(except)).count();
  }

  private List<ClubRecruitApplication> findInterviewees(ClubPost post) {
    return applicationRepository.findByPostIdOrderByCreatedAtAscId(post.getId()).stream().filter(it -> it.isInterviewee(post.getProcess())).toList();
  }

  private ClubRecruitApplication findInterviewee(ClubPost post, UUID id) {
    return requireInterviewee(post, applicationRepository.findByIdAndPostId(id, post.getId()));
  }

  private ClubRecruitApplication findMine(ClubPost post, UUID memberId) {
    return requireInterviewee(post, applicationRepository.findByPostIdAndMemberId(post.getId(), memberId));
  }

  private ClubRecruitApplication requireInterviewee(ClubPost post, Optional<ClubRecruitApplication> application) {
    ClubRecruitApplication found = application.orElseThrow(this::notFound);
    if (!found.isInterviewee(post.getProcess())) {
      throw new CustomException(ErrorCode.CLUB_INTERVIEW_NOT_READY);
    }
    return found;
  }

  private ClubRecruitInterview findInterview(UUID postId) {
    return interviewRepository.findById(postId).orElseThrow(() -> new CustomException(ErrorCode.CLUB_INTERVIEW_NOT_READY));
  }

  private ClubPost lock(UUID clubId, UUID postId) {
    clubMemberRepository.lock(clubId);
    return postRepository.findByIdAndClubId(postId, clubId).filter(ClubPost::isInApp).orElseThrow(this::notFound);
  }

  private String studentIdOf(ClubRecruitApplication application) {
    return memberRepository.findById(application.getMemberId()).orElseThrow(this::notFound).getStudentId();
  }

  private CustomException notFound() {
    return new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
  }
}
