package com.twinfang.sejongcampus.auth.application.service;

import com.twinfang.sejongcampus.academic.application.service.AcademicCollector;
import com.twinfang.sejongcampus.academic.application.service.AcademicService;
import com.twinfang.sejongcampus.academic.core.AcademicData;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSessionStore;
import com.twinfang.sejongcampus.auth.application.dto.request.SignupRequest;
import com.twinfang.sejongcampus.auth.application.service.SignupTicketStore.Pending;
import com.twinfang.sejongcampus.competency.application.service.CompetencyCollector;
import com.twinfang.sejongcampus.competency.application.service.CompetencyService;
import com.twinfang.sejongcampus.common.infrastructure.client.SchoolGate;
import com.twinfang.sejongcampus.member.core.PortalProfile;
import java.time.Duration;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.CompletableFuture;
import java.util.function.BiConsumer;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.invite.application.service.InviteService;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import kr.suhsaechan.sejongpeia.auth.model.SejongAuthResult;
import kr.suhsaechan.sejongpeia.auth.service.SuhSejongAuthEngine;
import kr.suhsaechan.sejongpeia.common.exception.SejongAuthErrorCode;
import kr.suhsaechan.sejongpeia.common.exception.SejongAuthException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

@Slf4j
@Service
@RequiredArgsConstructor
public class AuthService {

  private static final Duration FRESH = Duration.ofHours(6);

  private final SchoolGate schoolGate;
  private final SuhSejongAuthEngine sejongAuthEngine;
  private final MemberService memberService;
  private final LoginAttemptLimiter loginAttemptLimiter;
  private final SignupTicketStore signupTicketStore;
  private final CompetencyCollector competencyCollector;
  private final CompetencyService competencyService;
  private final AcademicCollector academicCollector;
  private final AcademicService academicService;
  private final SisSessionStore sisSessionStore;
  private final SuspensionRepository suspensionRepository;
  private final InviteService inviteService;
  private final ReviewAccount reviewAccount;
  private final SchoolCredentialService schoolCredentialService;

  public PortalProfile authenticate(String studentId, String password, String address) {
    loginAttemptLimiter.check(address, studentId);
    try {
      if (reviewAccount.matches(studentId)) {
        PortalProfile profile = reviewAccount.authenticate(studentId, password);
        requireNotSuspended(studentId);
        return profile;
      }
      SejongAuthResult result = authenticate(studentId, password);
      // 본인임을 확인한 뒤에만 정지됐다고 알린다
      requireNotSuspended(result.getStudentId());
      return new PortalProfile(
          result.getStudentId(), result.getName(), result.getMajor(), result.getGrade(), result.getStatus());
    } catch (CustomException e) {
      if (e.getErrorCode() == ErrorCode.WRONG_CREDENTIALS) {
        loginAttemptLimiter.recordFailure(address, studentId);
      }
      throw e;
    }
  }

  // 역량 점수나 성적에 동의한 회원이면 받은 지 오래됐을 때 로그인하면서 새로 받는다. 로그인은 기다리지 않는다
  // 이번 학기 성적은 여기서 받지 않고 화면을 열 때마다 학교에서 읽으므로, 게시 기간에도 늦지 않는다
  public Optional<Member> findMember(PortalProfile profile, String password) {
    Optional<Member> member = memberService.refreshConsented(profile);
    if (reviewAccount.matches(profile.studentId())) {
      return member;
    }
    member.ifPresent(found -> schoolCredentialService.save(found.getId(), password));
    member.filter(found -> found.getCompetencyConsentedAt() != null && isStale(found.getCompetencyFetchedAt()))
        .ifPresent(found -> saveWhenCollected(found, competencyCollector.collect(profile.studentId(), password), competencyService::save));
    member.filter(found -> academicService.isStale(found.getId(), FRESH))
        .ifPresent(found -> saveWhenCollected(found, academicCollector.collect(profile.studentId(), password), academicService::save));
    return member;
  }

  // 점수와 성적을 지금 받아 두고, 동의해야 비밀번호와 함께 저장한다
  public String issueSignupTicket(PortalProfile profile, String password) {
    if (reviewAccount.matches(profile.studentId())) {
      return signupTicketStore.put(profile, null, CompletableFuture.completedFuture(Optional.empty()),
          CompletableFuture.completedFuture(Optional.empty()));
    }
    return signupTicketStore.put(profile, password, competencyCollector.collect(profile.studentId(), password),
        academicCollector.collect(profile.studentId(), password));
  }

  // 동의하지 않으면 포털에서 받은 값을 버리고 비워서 돌려준다
  public Optional<Member> signup(SignupRequest request) {
    if (request.agreed() && (request.interests() == null || request.interests().isEmpty())) {
      throw new CustomException(ErrorCode.INVALID_SIGNUP);
    }
    Pending pending = signupTicketStore.take(request.ticket())
        .orElseThrow(() -> new CustomException(ErrorCode.TICKET_EXPIRED));
    if (!request.agreed()) {
      sisSessionStore.remove(pending.profile().studentId());
      return Optional.empty();
    }
    requireNotSuspended(pending.profile().studentId());
    String careerGoal = request.careerGoal() == null ? "" : request.careerGoal().strip();
    Member member = memberService.signup(
        pending.profile(), request.interests().stream().distinct().toList(), careerGoal, request.profile());
    if (pending.password() != null) {
      schoolCredentialService.save(member.getId(), pending.password());
    }
    academicService.consent(member.getId());
    inviteService.openWallet(member, request.inviteCode());
    saveWhenCollected(member, pending.competency(), competencyService::save);
    saveWhenCollected(member, pending.academic(), academicService::save);
    return Optional.of(member);
  }

  // 이미 가입한 회원이 다시 로그인하지 않고 성적을 받는다. 받은 뒤에만 동의를 남긴다
  public void receiveAcademic(UUID memberId, String password, String address) {
    String studentId = memberService.getMember(memberId).getStudentId();
    reviewAccount.requireSchoolAccount(studentId);
    authenticate(studentId, password, address);
    schoolCredentialService.save(memberId, password);
    AcademicData data;
    try {
      data = academicCollector.getNow(studentId, password);
    } catch (CustomException e) {
      throw e;
    } catch (RuntimeException e) {
      // 응답이나 입력값이 섞일 수 있는 예외 메시지는 남기지 않는다
      log.warn("학사정보시스템의 성적을 받지 못했습니다: {}", e.getClass().getSimpleName());
      throw new CustomException(ErrorCode.PORTAL_UNAVAILABLE);
    }
    academicService.consent(memberId);
    academicService.save(memberId, data);
  }

  // 저장한 비밀번호가 없거나 학교가 거절했을 때, 비밀번호를 다시 받아 학사정보시스템에 접속한다
  public void connectSchool(UUID memberId, String password, String address) {
    String studentId = memberService.getMember(memberId).getStudentId();
    reviewAccount.requireSchoolAccount(studentId);
    authenticate(studentId, password, address);
    schoolCredentialService.save(memberId, password);
    try {
      sisSessionStore.connect(studentId, password);
    } catch (CustomException e) {
      throw e;
    } catch (RuntimeException e) {
      log.warn("학사정보시스템에 접속하지 못했습니다: {}", e.getClass().getSimpleName());
      throw new CustomException(ErrorCode.PORTAL_UNAVAILABLE);
    }
  }

  private static boolean isStale(Instant fetchedAt) {
    return fetchedAt == null || fetchedAt.plus(FRESH).isBefore(Instant.now());
  }

  private static boolean isUnreachable(RuntimeException e) {
    return e instanceof SejongAuthException failed && (failed.getErrorCode() == SejongAuthErrorCode.CONNECTION_FAILED
        || failed.getErrorCode() == SejongAuthErrorCode.CONNECTION_TIMEOUT);
  }

  private void requireNotSuspended(String studentId) {
    if (suspensionRepository.isServiceSuspended(studentId)) {
      throw new CustomException(ErrorCode.MEMBER_SUSPENDED);
    }
  }

  private <T> void saveWhenCollected(Member member, CompletableFuture<Optional<T>> collected, BiConsumer<UUID, T> save) {
    collected.thenAccept(found -> found.ifPresent(value -> save.accept(member.getId(), value)))
        .exceptionally(e -> {
          log.error("학교에서 받은 값을 저장하지 못했습니다", e);
          return null;
        });
  }

  private SejongAuthResult authenticate(String studentId, String password) {
    try {
      return schoolGate.call(SchoolGate.PORTAL, () -> sejongAuthEngine.authenticate(studentId, password), AuthService::isUnreachable);
    } catch (SejongAuthException e) {
      log.warn("학교 인증 실패: {}", e.getErrorCode());
      throw new CustomException(switch (e.getErrorCode()) {
        case INVALID_CREDENTIALS, AUTHENTICATION_FAILED, INVALID_INPUT -> ErrorCode.WRONG_CREDENTIALS;
        case ACCOUNT_LOCKED, ACCOUNT_UNAVAILABLE -> ErrorCode.ACCOUNT_LOCKED;
        default -> ErrorCode.PORTAL_UNAVAILABLE;
      });
    }
  }
}
