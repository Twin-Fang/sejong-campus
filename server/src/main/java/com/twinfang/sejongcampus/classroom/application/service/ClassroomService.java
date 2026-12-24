package com.twinfang.sejongcampus.classroom.application.service;

import com.twinfang.sejongcampus.academic.application.service.SchoolSessionService;
import com.twinfang.sejongcampus.classroom.core.Classroom;
import com.twinfang.sejongcampus.classroom.core.ClassroomSlot;
import com.twinfang.sejongcampus.classroom.core.Reservation;
import com.twinfang.sejongcampus.classroom.core.ReservationForm;
import com.twinfang.sejongcampus.classroom.infrastructure.client.ClassroomClient;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 예약은 DB에 저장하지 않고 볼 때마다 학교에서 읽는다
@Service
@RequiredArgsConstructor
public class ClassroomService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final ClassroomClient classroomClient;
  private final SchoolSessionService schoolSessionService;

  public List<Classroom> findFree(UUID memberId, ClassroomSlot slot) {
    checkBookable(slot);
    return schoolSessionService.call(memberId, session -> classroomClient.findFree(session, slot));
  }

  public List<Reservation> getReservations(UUID memberId) {
    LocalDate today = LocalDate.now(SEOUL);
    return schoolSessionService.call(memberId, session -> classroomClient.getReservations(session, today.minusYears(1), today));
  }

  public Reservation reserve(UUID memberId, String classroomId, ClassroomSlot slot, ReservationForm form) {
    checkBookable(slot);
    LocalDate today = LocalDate.now(SEOUL);
    return schoolSessionService.call(memberId, session -> {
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
}
