package com.twinfang.sejongcampus.classroom.application.service;

import com.twinfang.sejongcampus.academic.application.service.SchoolSessionService;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession;
import com.twinfang.sejongcampus.classroom.core.Classroom;
import com.twinfang.sejongcampus.classroom.core.ClassroomSlot;
import com.twinfang.sejongcampus.classroom.core.Reservation;
import com.twinfang.sejongcampus.classroom.core.ReservationForm;
import com.twinfang.sejongcampus.classroom.infrastructure.client.ClassroomClient;
import com.twinfang.sejongcampus.classroom.infrastructure.repository.ClassroomReservationRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Service;

// 화면에 보이는 예약은 볼 때마다 학교에서 읽는다. DB에는 사용하는 날 아침에 알릴 것만 둔다
@Slf4j
@Service
@RequiredArgsConstructor
public class ClassroomService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final ClassroomClient classroomClient;
  private final SchoolSessionService schoolSessionService;
  private final ClassroomReservationRepository reservationRepository;
  private final PermitPdfMaker permitPdfMaker;

  public List<Classroom> findFree(UUID memberId, ClassroomSlot slot) {
    checkBookable(slot);
    return schoolSessionService.call(memberId, session -> classroomClient.findFree(session, slot));
  }

  public List<Reservation> getReservations(UUID memberId) {
    Instant askedAt = Instant.now();
    List<Reservation> reservations = schoolSessionService.call(memberId, this::readReservations);
    forgetCanceled(memberId, reservations, askedAt);
    return reservations;
  }

  /** 학번과 연락처가 들어 있어 저장하지 않고 부를 때마다 만든다 */
  public byte[] makePermit(UUID memberId, String number) {
    Reservation reservation = getReservations(memberId).stream().filter(it -> it.number().equals(number)).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    if (!reservation.confirmed()) {
      throw new CustomException(ErrorCode.RESERVATION_NOT_CONFIRMED);
    }
    return permitPdfMaker.make(reservation, LocalDate.now(SEOUL));
  }

  // 학생이 부른 일이 아니라, 이어 둔 학교 접속이 있을 때만 본다. 확인하지 못하면 예약이 남아 있는 것으로 둔다
  void removeCanceled(UUID memberId) {
    Instant askedAt = Instant.now();
    schoolSessionService.callIfConnected(memberId, this::readReservations)
        .ifPresent(reservations -> forgetCanceled(memberId, reservations, askedAt));
  }

  private List<Reservation> readReservations(SisSession session) {
    LocalDate today = LocalDate.now(SEOUL);
    return classroomClient.getReservations(session, today.minusYears(1), today);
  }

  private void forgetCanceled(UUID memberId, List<Reservation> remaining, Instant askedAt) {
    reservationRepository.deleteCanceled(memberId, remaining.stream().map(Reservation::number).toList(), askedAt);
  }

  public Reservation reserve(UUID memberId, String classroomId, ClassroomSlot slot, ReservationForm form) {
    checkBookable(slot);
    LocalDate today = LocalDate.now(SEOUL);
    Reservation reserved = schoolSessionService.call(memberId, session -> {
      // 버튼을 두 번 눌러도 뒤의 요청은 앞의 예약을 보고 멈춘다
      synchronized (session) {
        return classroomClient.reserve(session, classroomId, slot, form, today);
      }
    });
    try {
      reservationRepository.save(memberId, reserved);
    } catch (DataAccessException e) {
      // 학교에는 이미 예약했으므로, 아침 알림을 남기지 못해도 예약은 알려 준다
      log.error("사용허가서 알림을 보낼 예약을 저장하지 못했습니다", e);
    }
    return reserved;
  }

  private void checkBookable(ClassroomSlot slot) {
    if (!slot.isBookable(LocalDate.now(SEOUL))) {
      throw new CustomException(ErrorCode.INVALID_CLASSROOM_TIME);
    }
  }
}
