package com.twinfang.sejongcampus.auth.application.service;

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
  private final AccessTokenService accessTokenService;

  public String login(String studentId, String password) {
    SejongAuthResult result = authenticate(studentId, password);
    Member member = memberService.saveProfile(
        result.getStudentId(), result.getName(), result.getMajor(), result.getGrade());
    return accessTokenService.issue(member.getId());
  }

  private SejongAuthResult authenticate(String studentId, String password) {
    try {
      return sejongAuthEngine.authenticate(studentId, password);
    } catch (SejongAuthException e) {
      log.warn("학교 인증 실패: {}", e.getErrorCode());
      throw new CustomException(switch (e.getErrorCode()) {
        case INVALID_CREDENTIALS, AUTHENTICATION_FAILED, INVALID_INPUT -> ErrorCode.INVALID_CREDENTIALS;
        case ACCOUNT_LOCKED, ACCOUNT_UNAVAILABLE -> ErrorCode.SCHOOL_ACCOUNT_UNAVAILABLE;
        default -> ErrorCode.SCHOOL_AUTH_FAILED;
      });
    }
  }
}
