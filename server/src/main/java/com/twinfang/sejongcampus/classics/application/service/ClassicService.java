package com.twinfang.sejongcampus.classics.application.service;

import com.twinfang.sejongcampus.academic.application.service.SchoolSessionService;
import com.twinfang.sejongcampus.academic.infrastructure.client.SisSession;
import com.twinfang.sejongcampus.classics.core.ClassicBook;
import com.twinfang.sejongcampus.classics.core.ClassicExam;
import com.twinfang.sejongcampus.classics.core.ClassicProgress;
import com.twinfang.sejongcampus.classics.core.ClassicReservation;
import com.twinfang.sejongcampus.classics.infrastructure.client.ClassicClient;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

// 예약은 DB에 저장하지 않고 볼 때마다 학교에서 읽는다
@Service
@RequiredArgsConstructor
public class ClassicService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  // 학교는 다음 날부터 30일 뒤까지 예약을 받는다
  private static final int DAYS_AHEAD = 30;
  private static final Duration CACHE_TTL = Duration.ofMinutes(2);

  private record Exams(List<ClassicExam> rows, LocalDate from, Instant readAt) {
  }

  private final ClassicClient classicClient;
  private final SchoolSessionService schoolSessionService;
  // 한 달치를 읽는 데 학교에 날짜 수만큼 요청한다. 누가 봐도 같은 표라 함께 쓴다
  private Exams exams;

  public ClassicProgress getProgress(UUID memberId) {
    return schoolSessionService.call(memberId, session -> classicClient.getProgress(session, today()));
  }

  public List<ClassicBook> getBooks(UUID memberId) {
    return schoolSessionService.call(memberId, session -> readExams(session).stream()
        .filter(exam -> exam.id() != null).findFirst()
        .map(exam -> classicClient.getBooks(session, exam.id())).orElse(List.of()));
  }

  public List<ClassicExam> getExams(UUID memberId) {
    return schoolSessionService.call(memberId, this::readExams);
  }

  public ClassicReservation reserve(UUID memberId, String bookCode, String examId, LocalDate date) {
    LocalDate today = today();
    if (!date.isAfter(today) || date.isAfter(today.plusDays(DAYS_AHEAD))) {
      throw new CustomException(ErrorCode.INVALID_EXAM_REQUEST, "내일부터 한 달 안에서 날짜를 골라 주세요.");
    }
    return schoolSessionService.call(memberId, session -> {
      // 버튼을 두 번 눌러도 뒤의 요청은 앞의 예약을 보고 멈춘다
      synchronized (session) {
        try {
          return classicClient.reserve(session, bookCode, examId, date, today);
        } finally {
          forgetExams();
        }
      }
    });
  }

  // 본인 내역에 있는 예약번호만 학교에 보낸다
  public void cancel(UUID memberId, String id) {
    schoolSessionService.call(memberId, session -> {
      synchronized (session) {
        if (classicClient.getReservations(session, today()).stream().noneMatch(it -> it.cancelable() && id.equals(it.id()))) {
          throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND, "취소할 수 있는 예약을 찾지 못했어요. 내 예약을 다시 확인해 주세요.");
        }
        try {
          classicClient.cancel(session, id);
        } finally {
          forgetExams();
        }
        return null;
      }
    });
  }

  private synchronized List<ClassicExam> readExams(SisSession session) {
    LocalDate from = today().plusDays(1);
    if (exams == null || !exams.from().equals(from) || exams.readAt().plus(CACHE_TTL).isBefore(Instant.now())) {
      exams = new Exams(classicClient.findExams(session, from, today().plusDays(DAYS_AHEAD)), from, Instant.now());
    }
    return exams.rows();
  }

  private synchronized void forgetExams() {
    exams = null;
  }

  private static LocalDate today() {
    return LocalDate.now(SEOUL);
  }
}
