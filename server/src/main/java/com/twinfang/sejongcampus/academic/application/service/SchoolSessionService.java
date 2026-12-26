package com.twinfang.sejongcampus.academic.application.service;

import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSessionStore;
import com.twinfang.sejongcampus.auth.application.service.ReviewAccount;
import com.twinfang.sejongcampus.auth.application.service.SchoolCredentialService;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import kr.suhsaechan.sejongpeia.common.exception.SejongAuthErrorCode;
import kr.suhsaechan.sejongpeia.common.exception.SejongAuthException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

// 학사정보시스템 접속으로 학교에 요청한다. 접속이 끊겼으면 저장한 비밀번호로 한 번 다시 잇고, 그럴 수 없으면 SCHOOL_LOGIN_REQUIRED로 답한다
@Slf4j
@Service
@RequiredArgsConstructor
public class SchoolSessionService {

  private final SisSessionStore sisSessionStore;
  private final MemberService memberService;
  private final ReviewAccount reviewAccount;
  private final SchoolCredentialService schoolCredentialService;

  // work는 접속이 끊겨 거절당하면 처음부터 한 번 더 불린다. 예약처럼 보내는 일은 보낸 뒤의 실패를 SCHOOL_LOGIN_REQUIRED나
  // SejongAuthException으로 던지지 않아야 두 번 보내지 않는다
  public <T> T call(UUID memberId, Function<SisSession, T> work) {
    String studentId = memberService.getMember(memberId).getStudentId();
    reviewAccount.requireSchoolAccount(studentId);
    Optional<SisSession> connected = sisSessionStore.find(studentId);
    if (connected.isPresent()) {
      try {
        return request(connected.get(), work);
      } catch (CustomException e) {
        if (e.getErrorCode() != ErrorCode.SCHOOL_LOGIN_REQUIRED) {
          throw e;
        }
        sisSessionStore.remove(studentId, connected.get());
      }
    }
    SisSession session = reconnect(memberId);
    try {
      return request(session, work);
    } catch (CustomException e) {
      if (e.getErrorCode() != ErrorCode.SCHOOL_LOGIN_REQUIRED) {
        throw e;
      }
      // 방금 이은 접속도 받아 주지 않으면 비밀번호를 다시 받아도 소용없다
      sisSessionStore.remove(studentId, session);
      throw new CustomException(ErrorCode.PORTAL_UNAVAILABLE);
    }
  }

  // 학생이 부르지 않은 확인에만 쓴다. 이어 둔 접속이 없거나 답을 받지 못하면 새로 잇지 않고 비운다
  public <T> Optional<T> callIfConnected(UUID memberId, Function<SisSession, T> work) {
    try {
      return sisSessionStore.find(memberService.getMember(memberId).getStudentId()).map(session -> request(session, work));
    } catch (RuntimeException e) {
      log.warn("이어 둔 접속으로 학교에 확인하지 못했습니다: {}", e.getClass().getSimpleName());
      return Optional.empty();
    }
  }

  private SisSession reconnect(UUID memberId) {
    try {
      return schoolCredentialService.login(memberId, (studentId, password) ->
          sisSessionStore.find(studentId).orElseGet(() -> sisSessionStore.connect(studentId, password)));
    } catch (CustomException e) {
      throw e;
    } catch (RuntimeException e) {
      // 응답이나 입력값이 섞일 수 있는 예외 메시지는 남기지 않는다
      log.warn("학사정보시스템에 다시 접속하지 못했습니다: {}", e.getClass().getSimpleName());
      throw new CustomException(ErrorCode.PORTAL_UNAVAILABLE);
    }
  }

  private <T> T request(SisSession session, Function<SisSession, T> work) {
    try {
      return work.apply(session);
    } catch (SejongAuthException e) {
      if (e.getErrorCode() == SejongAuthErrorCode.DATA_FETCH_FAILED) {
        log.warn("학사정보시스템이 요청을 처리하지 못했습니다: {}", e.getErrorCode());
        throw new CustomException(ErrorCode.PORTAL_UNAVAILABLE);
      }
      throw new CustomException(ErrorCode.SCHOOL_LOGIN_REQUIRED);
    } catch (IllegalStateException e) {
      log.warn("학사정보시스템에 연결하지 못했습니다: {}", e.getMessage());
      throw new CustomException(ErrorCode.PORTAL_UNAVAILABLE);
    }
  }
}
