package com.twinfang.sejongcampus.auth.application.service;

import com.twinfang.sejongcampus.auth.application.dto.request.SignupRequest;
import com.twinfang.sejongcampus.member.core.PortalProfile;
import java.util.Optional;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import kr.suhsaechan.sejongpeia.auth.model.SejongAuthResult;
import kr.suhsaechan.sejongpeia.auth.service.SuhSejongAuthEngine;
import kr.suhsaechan.sejongpeia.common.exception.SejongAuthException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

@Slf4j
@Service
@RequiredArgsConstructor
public class AuthService {

  private final SuhSejongAuthEngine sejongAuthEngine;
  private final MemberService memberService;
  private final LoginAttemptLimiter loginAttemptLimiter;
  private final SignupTicketStore signupTicketStore;

  public PortalProfile authenticate(String studentId, String password, String address) {
    loginAttemptLimiter.check(address, studentId);
    try {
      SejongAuthResult result = authenticate(studentId, password);
      return new PortalProfile(
          result.getStudentId(), result.getName(), result.getMajor(), result.getGrade(), result.getStatus());
    } catch (CustomException e) {
      if (e.getErrorCode() == ErrorCode.WRONG_CREDENTIALS) {
        loginAttemptLimiter.recordFailure(address, studentId);
      }
      throw e;
    }
  }

  public Optional<Member> findMember(PortalProfile profile) {
    return memberService.refreshConsented(profile);
  }

  public String issueSignupTicket(PortalProfile profile) {
    return signupTicketStore.put(profile);
  }

  // 동의하지 않으면 포털에서 받은 값을 버리고 비워서 돌려준다
  public Optional<Member> signup(SignupRequest request) {
    if (request.agreed() && (request.interests() == null || request.interests().isEmpty())) {
      throw new CustomException(ErrorCode.INVALID_SIGNUP);
    }
    PortalProfile profile = signupTicketStore.take(request.ticket())
        .orElseThrow(() -> new CustomException(ErrorCode.TICKET_EXPIRED));
    if (!request.agreed()) {
      return Optional.empty();
    }
    String careerGoal = request.careerGoal() == null ? "" : request.careerGoal().strip();
    return Optional.of(memberService.signup(
        profile, request.interests().stream().distinct().toList(), careerGoal, request.profile()));
  }

  private SejongAuthResult authenticate(String studentId, String password) {
    try {
      return sejongAuthEngine.authenticate(studentId, password);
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
