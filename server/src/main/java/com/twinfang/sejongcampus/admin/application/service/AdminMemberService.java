package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.admin.application.dto.request.SuspendRequest;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminActivityResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberCountsResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminMemberSummaryResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.AdminQuestionResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.MemberActivityResponse;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.admin.core.MemberActivityKind;
import com.twinfang.sejongcampus.admin.core.MemberSeen;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminMemberRepository;
import com.twinfang.sejongcampus.admin.infrastructure.repository.MemberActivityRepository;
import com.twinfang.sejongcampus.appadmin.infrastructure.repository.AppAdminRepository;
import com.twinfang.sejongcampus.auth.application.service.LoginAttemptLimiter;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.competency.application.service.CompetencyService;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.member.application.dto.response.SuspensionResponse;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import com.twinfang.sejongcampus.search.infrastructure.entity.QuestionHistory;
import com.twinfang.sejongcampus.search.infrastructure.repository.QuestionHistoryRepository;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.EnumSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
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
  // 채팅과 AI 질문은 앱에서 보지 않는다. 신고(REPORT)에도 신고한 채팅과 질문의 내용이 들어 있어 뺀다
  private static final Set<MemberActivityKind> APP_ACTIVITIES = EnumSet.of(MemberActivityKind.COMMUNITY, MemberActivityKind.MARKET,
      MemberActivityKind.GATHER, MemberActivityKind.REVIEW, MemberActivityKind.EXAM, MemberActivityKind.CLUB);
  private static final Sort LATEST = Sort.by(Sort.Direction.DESC, "createdAt");

  private final MemberService memberService;
  private final MemberRepository memberRepository;
  private final AcademicService academicService;
  private final CompetencyService competencyService;
  private final LoginAttemptLimiter loginAttemptLimiter;
  private final QuestionHistoryRepository questionHistoryRepository;
  private final SuspensionRepository suspensionRepository;
  private final AdminMemberRepository adminMemberRepository;
  private final AdminActionRepository adminActionRepository;
  private final AppAdminRepository appAdminRepository;
  private final MemberActivityRepository memberActivityRepository;
  private final FileService fileService;

  /** seen이 null이면 접속으로 거르지 않고 최근에 가입한 순서로 준다 */
  @Transactional(readOnly = true)
  public Page<AdminMemberSummaryResponse> search(String query, boolean suspendedOnly, MemberSeen seen, int page, int size) {
    return adminMemberRepository.search(query.strip(), suspendedOnly, seen, PageRequest.of(page, size));
  }

  @Transactional(readOnly = true)
  public AdminMemberCountsResponse getCounts() {
    return adminMemberRepository.count();
  }

  public AdminMemberResponse getMember(UUID memberId, String admin) {
    Member member = findMember(memberId);
    adminActionRepository.insertView(admin, member.getStudentId());
    return AdminMemberResponse.of(member, academicService.getAcademic(memberId),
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

  /** memberId가 null이면 모든 학생의 최근 활동이다. deletedOnly면 학생이 지운 것만 준다. 관리자가 볼 수 없는 종류는 뺀다 */
  @Transactional(readOnly = true)
  public Page<MemberActivityResponse> getMemberActivities(UUID memberId, CurrentAdmin admin, MemberActivityKind kind, boolean deletedOnly, int page, int size) {
    Set<MemberActivityKind> visible = EnumSet.allOf(MemberActivityKind.class);
    visible.removeIf(it -> it.getPermission() != null && !admin.has(it.getPermission()));
    // 신고에는 신고한 AI 질문의 내용도 들어 있다
    if (!admin.has(AdminPermission.QUESTION_VIEW)) {
      visible.remove(MemberActivityKind.REPORT);
    }
    if (kind != null && !visible.contains(kind)) {
      throw new CustomException(ErrorCode.ADMIN_NO_PERMISSION);
    }
    Page<MemberActivityResponse> found = memberActivityRepository.find(memberId,
        kind == null ? visible : Set.of(kind), deletedOnly, PageRequest.of(page, size));
    Map<UUID, List<FileResponse>> files = fileService.findKept(found.stream().map(MemberActivityResponse::targetId).filter(Objects::nonNull).toList());
    return found.map(activity -> activity.targetId() == null ? activity : activity.withFiles(files.getOrDefault(activity.targetId(), List.of())));
  }

  /** 앱 관리자에게 보일 한 학생의 활동 */
  @Transactional(readOnly = true)
  public Page<MemberActivityResponse> getAppActivities(UUID memberId, int page, int size) {
    return memberActivityRepository.find(memberId, APP_ACTIVITIES, false, PageRequest.of(page, size));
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
    // 정지하면 관리자로도 들어올 수 없어, 다른 관리자가 최고 관리자를 내보내는 길이 된다
    if (appAdminRepository.findAdmin(memberId).filter(CurrentAdmin::owner).isPresent()) {
      throw new CustomException(ErrorCode.APP_ADMIN_OWNER);
    }
    String reason = request.reason().strip();
    Instant endsAt = request.days() == null ? null : Instant.now().plus(Duration.ofDays(request.days()));
    suspensionRepository.liftActive(studentId, request.scope(), admin);
    suspensionRepository.insert(studentId, request.scope(), reason, admin, endsAt);
    adminActionRepository.insert(admin, AdminActionType.SUSPEND, studentId, "%s %s · %s".formatted(
        switch (request.scope()) {
          case COMMUNITY -> "커뮤니티";
          case SERVICE -> "서비스 전체";
          case EXAM -> "족보 판매";
        }, request.days() == null ? "영구" : request.days() + "일", reason));
  }

  public void deletePhoto(UUID memberId, String admin) {
    Member member = findMember(memberId);
    if (member.getPhotoUrl() == null) {
      return;
    }
    memberService.updatePhoto(memberId, null);
    adminActionRepository.insert(admin, AdminActionType.PROFILE_PHOTO_DELETE, member.getStudentId(), "");
  }

  // 탈퇴한 학생의 정지도 풀 수 있게 회원이 아니라 정지로 찾는다
  public void lift(long suspensionId, String admin) {
    SuspensionResponse found = suspensionRepository.findById(suspensionId)
        .filter(SuspensionResponse::active)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    suspensionRepository.liftActive(found.studentId(), found.scope(), admin);
    adminActionRepository.insert(admin, AdminActionType.LIFT, found.studentId(), found.reason());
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
      adminActionRepository.insert(admin, AdminActionType.LOGIN_UNLOCK, mask(studentId), "");
    }
    return unlocked;
  }

  // 짧은 아이디는 뒤까지 보이면 거의 드러나서 앞 두 글자만 남긴다
  private String mask(String studentId) {
    int length = studentId.length();
    return studentId.substring(0, Math.min(2, length)) + "****" + (length < 8 ? "" : studentId.substring(length - 2));
  }

  // 학생 API의 getMember는 401을 주므로 관리자가 로그아웃되지 않게 404로 답한다
  private Member findMember(UUID memberId) {
    return memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
