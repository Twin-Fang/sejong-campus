package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import com.twinfang.sejongcampus.space.core.SpaceDay;
import com.twinfang.sejongcampus.timetable.core.Lecture;
import com.twinfang.sejongcampus.timetable.core.Lecture.Slot;
import com.twinfang.sejongcampus.timetable.infrastructure.client.LectureReader;
import com.twinfang.sejongcampus.timetable.infrastructure.entity.Timetable;
import com.twinfang.sejongcampus.timetable.infrastructure.repository.TimetableRepository;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.format.TextStyle;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Locale;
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
  private static final int MINUTES_BEFORE = 10;
  // 서버를 배포하느라 제때 보내지 못했으면 이만큼 남았을 때까지는 늦게라도 보낸다
  private static final int LATEST_MINUTES = 5;

  private final SettingService settingService;
  private final LectureReader lectureReader;
  private final TimetableRepository timetableRepository;
  private final NotificationSettingService notificationSettingService;
  private final NotificationSender notificationSender;

  private record Starting(Lecture lecture, String time, long minutesLeft) {
  }

  @Scheduled(cron = "${app.notification.class-cron:0 * 7-22 * * *}", zone = ZONE)
  void sendStarting() {
    notifyStarting(LocalDateTime.now(ZoneId.of(ZONE)));
  }

  void notifyStarting(LocalDateTime now) {
    LocalDate today = now.toLocalDate();
    Term term = Term.at(today);
    if (!isInTerm(term, today) || SpaceDay.isHoliday(today)) {
      return;
    }
    List<Starting> starting = lectureReader.getLectures(term).stream()
        .flatMap(lecture -> findStarting(lecture, now).stream()).toList();
    if (starting.isEmpty()) {
      return;
    }
    Map<UUID, NotificationSetting> settings = notificationSettingService.findReachable();
    List<Timetable> mains = timetableRepository.findByYearAndTermCodeOrderByCreatedAt(term.year(), term.code()).stream()
        .collect(Collectors.groupingBy(Timetable::getMemberId)).values().stream()
        .flatMap(timetables -> Timetable.findMain(timetables).stream())
        .filter(timetable -> settings.containsKey(timetable.getMemberId())
            && settings.get(timetable.getMemberId()).isOn(NotificationKind.CLASS_START))
        .toList();
    starting.forEach(it -> send(it, today, mains));
  }

  private boolean isInTerm(Term term, LocalDate today) {
    boolean first = "10".equals(term.code());
    Optional<LocalDate> start = settingService.getDate(first ? SettingDefinition.TERM_FIRST_START : SettingDefinition.TERM_SECOND_START);
    Optional<LocalDate> end = settingService.getDate(first ? SettingDefinition.TERM_FIRST_END : SettingDefinition.TERM_SECOND_END);
    return start.isPresent() && end.isPresent() && !today.isBefore(start.get()) && !today.isAfter(end.get());
  }

  private Optional<Starting> findStarting(Lecture lecture, LocalDateTime now) {
    String day = now.getDayOfWeek().getDisplayName(TextStyle.SHORT, Locale.KOREAN);
    List<Slot> today = lecture.slots().stream().filter(slot -> slot.day().equals(day)).toList();
    return today.stream()
        // 연강은 쉬는 시간 없이 나눠 적혀 있어 첫 시간만 알린다
        .filter(slot -> today.stream().noneMatch(before -> before.end().equals(slot.start())))
        .map(slot -> new Starting(lecture, slot.start(), minutesUntil(now.toLocalTime(), slot.start())))
        .filter(it -> it.minutesLeft() >= LATEST_MINUTES && it.minutesLeft() <= MINUTES_BEFORE)
        .findFirst();
  }

  private long minutesUntil(LocalTime now, String start) {
    return ChronoUnit.MINUTES.between(now.truncatedTo(ChronoUnit.MINUTES), LocalTime.parse(start));
  }

  private void send(Starting starting, LocalDate today, List<Timetable> mains) {
    Lecture lecture = starting.lecture();
    List<UUID> memberIds = mains.stream().filter(timetable -> timetable.getLectureKeys().contains(lecture.key()))
        .map(Timetable::getMemberId).toList();
    if (memberIds.isEmpty()) {
      return;
    }
    String place = lecture.room().isEmpty() ? "" : lecture.room() + "에서 ";
    int delivered = notificationSender.send(memberIds, NotificationMessage.of(NotificationDomain.ACADEMIC,
        "CLASS:%s:%s:%s".formatted(today, starting.time(), lecture.key()),
        "%d분 뒤 %s 수업이 시작돼요".formatted(starting.minutesLeft(), lecture.name()),
        "%s%s에 시작해요. 출석 체크를 잊지 마세요.".formatted(place, starting.time()), "/timetable"));
    if (delivered > 0) {
      log.info("수업 시작 알림을 보냈습니다: {} {} (받은 기기 {}대)", today, starting.time(), delivered);
    }
  }
}
