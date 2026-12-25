package com.twinfang.sejongcampus.academic.application.service;

import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSessionStore;
import com.twinfang.sejongcampus.auth.application.service.ReviewAccount;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import java.util.UUID;
import java.util.function.Function;
import kr.suhsaechan.sejongpeia.common.exception.SejongAuthErrorCode;
import kr.suhsaechan.sejongpeia.common.exception.SejongAuthException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

// 로그인할 때 만든 학사정보시스템 접속으로 학교에 요청한다. 접속이 끊겼으면 SCHOOL_LOGIN_REQUIRED로 답한다
@Slf4j
@Service
@RequiredArgsConstructor
public class SchoolSessionService {

  private final SisSessionStore sisSessionStore;
  private final MemberService memberService;
  private final ReviewAccount reviewAccount;

  public SisSession require(String studentId) {
    reviewAccount.requireSchoolAccount(studentId);
    return sisSessionStore.find(studentId).orElseThrow(() -> new CustomException(ErrorCode.SCHOOL_LOGIN_REQUIRED));
  }

  public <T> T call(UUID memberId, Function<SisSession, T> work) {
    String studentId = memberService.getMember(memberId).getStudentId();
    SisSession session = require(studentId);
    try {
      return work.apply(session);
    } catch (SejongAuthException e) {
      if (e.getErrorCode() == SejongAuthErrorCode.DATA_FETCH_FAILED) {
        log.warn("학사정보시스템이 요청을 처리하지 못했습니다: {}", e.getErrorCode());
        throw new CustomException(ErrorCode.PORTAL_UNAVAILABLE);
      }
      sisSessionStore.remove(studentId);
      throw new CustomException(ErrorCode.SCHOOL_LOGIN_REQUIRED);
    } catch (IllegalStateException e) {
      log.warn("학사정보시스템에 연결하지 못했습니다: {}", e.getMessage());
      throw new CustomException(ErrorCode.PORTAL_UNAVAILABLE);
    }
  }
}
