package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import com.twinfang.sejongcampus.timetable.application.service.ClassTimeService;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.infrastructure.client.LectureReader;
import com.twinfang.sejongcampus.timetable.infrastructure.entity.Timetable;
import com.twinfang.sejongcampus.timetable.infrastructure.repository.TimetableRepository;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** 학기 중에 대표 시간표의 수업이 시작하기 10분 전에 출석을 알린다. 휴강은 알 수 없어 그대로 알린다 */
@Slf4j
@Component
@RequiredArgsConstructor
class ClassStartNotifier {

  private static final String ZONE = "Asia/Seoul";
  private static final ZoneId SEOUL = ZoneId.of(ZONE);
  // 서버를 배포하느라 제때 보내지 못했으면 이만큼 남았을 때까지는 늦게라도 보낸다
  private static final int LATEST_MINUTES = 5;

  private final ClassTimeService classTimeService;
  private final LectureReader lectureReader;
  private final TimetableRepository timetableRepository;
  private final NotificationSettingService notificationSettingService;
  private final NotificationSender notificationSender;

  private record Starting(Lecture lecture, LocalDateTime start, long minutesLeft) {
  }

  @Scheduled(cron = "${app.notification.class-cron:0 * 7-22 * * *}", zone = ZONE)
  void sendStarting() {
    notifyStarting(LocalDateTime.now(SEOUL));
  }

  void notifyStarting(LocalDateTime now) {
    LocalDate today = now.toLocalDate();
    Term term = Term.at(today);
    if (!classTimeService.isClassDay(today)) {
      return;
    }
    List<Starting> starting = lectureReader.getLectures(term).stream()
        .flatMap(lecture -> findStarting(lecture, now).stream()).toList();
    if (starting.isEmpty()) {
      return;
    }
    Map<UUID, NotificationSetting> settings = notificationSettingService.findReceivers();
    List<Timetable> mains = timetableRepository.findByYearAndTermCodeOrderByCreatedAt(term.year(), term.code()).stream()
        .collect(Collectors.groupingBy(Timetable::getMemberId)).values().stream()
        .flatMap(timetables -> Timetable.findMain(timetables).stream())
        .filter(timetable -> settings.containsKey(timetable.getMemberId())
            && settings.get(timetable.getMemberId()).isOn(NotificationKind.CLASS_START))
        .toList();
    starting.forEach(it -> send(it, today, mains));
  }

  private Optional<Starting> findStarting(Lecture lecture, LocalDateTime now) {
    return classTimeService.findStarts(lecture, now.toLocalDate()).stream()
        .map(start -> new Starting(lecture, start, ChronoUnit.MINUTES.between(now.truncatedTo(ChronoUnit.MINUTES), start)))
        .filter(it -> it.minutesLeft() >= LATEST_MINUTES && it.minutesLeft() <= ClassTimeService.ATTENDANCE_OPENS_MINUTES)
        .findFirst();
  }

  private void send(Starting starting, LocalDate today, List<Timetable> mains) {
    Lecture lecture = starting.lecture();
    List<UUID> memberIds = mains.stream().filter(timetable -> timetable.getLectureKeys().contains(lecture.key()))
        .map(Timetable::getMemberId).toList();
    if (memberIds.isEmpty()) {
      return;
    }
    LocalTime time = starting.start().toLocalTime();
    // 앱은 이 시각까지 학교 앱을 바로 연다. 모르는 앱과 웹은 시간표만 연다
    long attendUntil = classTimeService.attendanceClosesAt(starting.start()).atZone(SEOUL).toInstant().toEpochMilli();
    String place = lecture.room().isEmpty() ? "" : lecture.room() + "에서 ";
    int delivered = notificationSender.send(memberIds, NotificationMessage.of(NotificationDomain.ACADEMIC,
        "CLASS:%s:%s:%s".formatted(today, time, lecture.key()),
        "%d분 뒤 %s 수업이 시작돼요".formatted(starting.minutesLeft(), lecture.name()),
        "%s%s에 시작해요. 출석 체크를 잊지 마세요.".formatted(place, time),
        "/timetable?attendUntil=" + attendUntil));
    if (delivered > 0) {
      log.info("수업 시작 알림을 보냈습니다: {} {} (받은 기기 {}대)", today, time, delivered);
    }
  }
}
