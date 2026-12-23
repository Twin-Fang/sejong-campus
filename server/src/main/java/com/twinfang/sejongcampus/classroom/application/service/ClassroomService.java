package com.twinfang.sejongcampus.classroom.application.service;

import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSessionStore;
import com.twinfang.sejongcampus.classroom.core.Classroom;
import com.twinfang.sejongcampus.classroom.core.ClassroomSlot;
import com.twinfang.sejongcampus.classroom.core.Reservation;
import com.twinfang.sejongcampus.classroom.core.ReservationForm;
import com.twinfang.sejongcampus.classroom.infrastructure.client.ClassroomClient;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.UUID;
import java.util.function.Function;
import kr.suhsaechan.sejongpeia.common.exception.SejongAuthErrorCode;
import kr.suhsaechan.sejongpeia.common.exception.SejongAuthException;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

// 예약은 DB에 저장하지 않고 볼 때마다 학교에서 읽는다
@Slf4j
@Service
@RequiredArgsConstructor
public class ClassroomService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final ClassroomClient classroomClient;
  private final SisSessionStore sisSessionStore;
  private final MemberService memberService;

  public List<Classroom> findFree(UUID memberId, ClassroomSlot slot) {
    checkBookable(slot);
    return withSession(memberId, session -> classroomClient.findFree(session, slot));
  }

  public List<Reservation> getReservations(UUID memberId) {
    LocalDate today = LocalDate.now(SEOUL);
    return withSession(memberId, session -> classroomClient.getReservations(session, today.minusYears(1), today));
  }

  public Reservation reserve(UUID memberId, String classroomId, ClassroomSlot slot, ReservationForm form) {
    checkBookable(slot);
    LocalDate today = LocalDate.now(SEOUL);
    return withSession(memberId, session -> {
      // 버튼을 두 번 눌러도 뒤의 요청은 앞의 예약을 보고 멈춘다
      synchronized (session) {
        return classroomClient.reserve(session, classroomId, slot, form, today);
      }
    });
  }

  private void checkBookable(ClassroomSlot slot) {
    if (!slot.isBookable(LocalDate.now(SEOUL))) {
      throw new CustomException(ErrorCode.INVALID_CLASSROOM_TIME);
    }
  }

  private <T> T withSession(UUID memberId, Function<SisSession, T> work) {
    String studentId = memberService.getMember(memberId).getStudentId();
    SisSession session = sisSessionStore.find(studentId)
        .orElseThrow(() -> new CustomException(ErrorCode.SCHOOL_LOGIN_REQUIRED));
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
