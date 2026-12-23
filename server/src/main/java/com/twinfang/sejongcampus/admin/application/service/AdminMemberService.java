package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.admin.application.dto.request.SuspendRequest;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminActivityResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberSummaryResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminQuestionResponse;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminMemberRepository;
import com.twinfang.sejongcampus.auth.application.service.LoginAttemptLimiter;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.competency.application.service.CompetencyService;
import com.twinfang.sejongcampus.member.application.dto.response.SuspensionResponse;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import com.twinfang.sejongcampus.search.application.service.QuestionLimiter;
import com.twinfang.sejongcampus.search.infrastructure.entity.QuestionHistory;
import com.twinfang.sejongcampus.search.infrastructure.repository.QuestionHistoryRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.WithdrawnQuestionUsageRepository;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

// 회원에게 한 일은 모두 같은 트랜잭션에서 관리 기록에 남긴다
@Service
@RequiredArgsConstructor
@Transactional
public class AdminMemberService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final Sort LATEST = Sort.by(Sort.Direction.DESC, "createdAt");

  private final MemberService memberService;
  private final MemberRepository memberRepository;
  private final AcademicService academicService;
  private final CompetencyService competencyService;
  private final QuestionLimiter questionLimiter;
  private final LoginAttemptLimiter loginAttemptLimiter;
  private final QuestionHistoryRepository questionHistoryRepository;
  private final WithdrawnQuestionUsageRepository withdrawnQuestionUsageRepository;
  private final SuspensionRepository suspensionRepository;
  private final AdminMemberRepository adminMemberRepository;
  private final AdminActionRepository adminActionRepository;

  @Transactional(readOnly = true)
  public Page<AdminMemberSummaryResponse> search(String query, int page, int size) {
    return adminMemberRepository.search(query.strip(), PageRequest.of(page, size));
  }

  public AdminMemberResponse getMember(UUID memberId, String admin) {
    Member member = findMember(memberId);
    adminActionRepository.insertView(admin, member.getStudentId());
    return AdminMemberResponse.of(member, questionLimiter.remaining(memberId), academicService.getAcademic(memberId),
        competencyService.getCompetency(memberId), adminMemberRepository.findSaves(memberId),
        adminMemberRepository.findViews(memberId), suspensionRepository.findByStudentId(member.getStudentId()));
  }

  @Transactional(readOnly = true)
  public Page<AdminQuestionResponse> getMemberQuestions(UUID memberId, int page, int size) {
    Member member = findMember(memberId);
    return questionHistoryRepository.findByMemberId(memberId, PageRequest.of(page, size, LATEST))
        .map(history -> AdminQuestionResponse.of(history, member));
  }

  @Transactional(readOnly = true)
  public Page<AdminQuestionResponse> getQuestions(int page, int size) {
    Page<QuestionHistory> found = questionHistoryRepository.findAll(PageRequest.of(page, size, LATEST));
    Map<UUID, Member> members = memberRepository.findAllById(
            found.stream().map(QuestionHistory::getMemberId).distinct().toList()).stream()
        .collect(Collectors.toMap(Member::getId, Function.identity()));
    return found.map(history -> AdminQuestionResponse.of(history, members.get(history.getMemberId())));
  }

  @Transactional(readOnly = true)
  public AdminActivityResponse getActivity() {
    return new AdminActivityResponse(adminMemberRepository.findLoginFailures(LocalDate.now(SEOUL)),
        adminMemberRepository.findCrawlFinishedAt());
  }

  @Transactional(readOnly = true)
  public Page<AdminActionResponse> getActions(int page, int size) {
    return adminActionRepository.findAll(PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public Page<SuspensionResponse> getActiveSuspensions(int page, int size) {
    return suspensionRepository.findActive(PageRequest.of(page, size));
  }

  public void suspend(UUID memberId, SuspendRequest request, String admin) {
    String studentId = findMember(memberId).getStudentId();
    String reason = request.reason().strip();
    Instant endsAt = request.days() == null ? null : Instant.now().plus(Duration.ofDays(request.days()));
    suspensionRepository.liftActive(studentId, request.scope(), admin);
    suspensionRepository.insert(studentId, request.scope(), reason, admin, endsAt);
    adminActionRepository.insert(admin, AdminActionType.SUSPEND, studentId, "%s %s · %s".formatted(
        switch (request.scope()) {
          case COMMUNITY -> "커뮤니티";
          case SERVICE -> "서비스 전체";
        }, request.days() == null ? "영구" : request.days() + "일", reason));
  }

  // 탈퇴한 학생의 정지도 풀 수 있게 회원이 아니라 정지로 찾는다
  public void lift(long suspensionId, String admin) {
    SuspensionResponse found = suspensionRepository.findById(suspensionId)
        .filter(SuspensionResponse::active)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    suspensionRepository.liftActive(found.studentId(), found.scope(), admin);
    adminActionRepository.insert(admin, AdminActionType.LIFT, found.studentId(), found.reason());
  }

  public void resetQuestions(UUID memberId, String admin) {
    Member member = findMember(memberId);
    member.resetQuestions();
    withdrawnQuestionUsageRepository.delete(member.getStudentId());
    adminActionRepository.insert(admin, AdminActionType.RESET_QUESTIONS, member.getStudentId(), "");
  }

  public void withdraw(UUID memberId, String studentId, String admin) {
    if (!findMember(memberId).getStudentId().equals(studentId.strip())) {
      throw new CustomException(ErrorCode.STUDENT_ID_MISMATCH);
    }
    memberService.withdraw(memberId);
    adminActionRepository.insert(admin, AdminActionType.WITHDRAW, studentId.strip(), "");
  }

  // 가입하지 않은 사람의 학번일 수 있어 기한 없이 남는 관리 기록에는 가운데를 가려 남긴다
  public boolean unlockLogin(String studentId, String admin) {
    boolean unlocked = loginAttemptLimiter.reset(studentId);
    if (unlocked) {
      adminActionRepository.insert(admin, AdminActionType.LOGIN_UNLOCK,
          studentId.substring(0, 2) + "****" + studentId.substring(6), "");
    }
    return unlocked;
  }

  // 학생 API의 getMember는 401을 주므로 관리자가 로그아웃되지 않게 404로 답한다
  private Member findMember(UUID memberId) {
    return memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
