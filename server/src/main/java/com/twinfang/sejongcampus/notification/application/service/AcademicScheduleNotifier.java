package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import kr.suhsaechan.sejongpeia.publicdata.SejongPublicData;
import kr.suhsaechan.sejongpeia.publicdata.model.CalendarEvent;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

/** 학사일정에 있는 수강신청, 등록, 휴학·복학, 성적 열람을 하루 전과 시작하는 날에 알린다 */
@Slf4j
@Component
@RequiredArgsConstructor
class AcademicScheduleNotifier {

  private static final DateTimeFormatter DAY = DateTimeFormatter.ofPattern("M월 d일");
  // 학교가 응답하지 않으면 빈 목록이 온다. 일정이 하나도 없는 달은 없어 넉넉한 기간으로 물어 둘을 가린다
  private static final int WINDOW_DAYS = 60;
  // 성적 입력과 마감은 교수님의 일정이라 열람만 알린다
  private static final Map<NotificationKind, Pattern> TITLES = Map.of(
      NotificationKind.COURSE_REGISTRATION, Pattern.compile("수강신청"),
      NotificationKind.TUITION, Pattern.compile("학기 등록"),
      NotificationKind.LEAVE_AND_RETURN, Pattern.compile("휴학|복학"),
      NotificationKind.GRADE, Pattern.compile("성적 열람"));

  private final SejongPublicData publicData;
  private final NotificationSender notificationSender;

  private record Schedule(NotificationKind kind, String title, LocalDate startsOn, LocalDate endsOn) {
  }

  void notifyStarting(LocalDate day, boolean tomorrow, Map<UUID, NotificationSetting> settings) {
    List<Schedule> starting = findStarting(day);
    if (starting.isEmpty()) {
      return;
    }
    settings.values().stream()
        .collect(Collectors.groupingBy(setting -> starting.stream().filter(schedule -> setting.isOn(schedule.kind())).toList(),
            Collectors.mapping(NotificationSetting::getMemberId, Collectors.toList())))
        .forEach((wanted, memberIds) -> {
          if (!wanted.isEmpty()) {
            notificationSender.send(memberIds, toMessage(wanted, day, tomorrow));
          }
        });
  }

  private List<Schedule> findStarting(LocalDate day) {
    List<CalendarEvent> events = publicData.calendar(day.toString(), day.plusDays(WINDOW_DAYS).toString());
    if (events.isEmpty()) {
      log.warn("학사일정을 받지 못해 {} 일정을 알리지 못했습니다", day);
    }
    return events.stream().filter(event -> day.toString().equals(event.getStartDate())).map(this::toSchedule).flatMap(Optional::stream).toList();
  }

  private Optional<Schedule> toSchedule(CalendarEvent event) {
    return TITLES.entrySet().stream().filter(entry -> entry.getValue().matcher(event.getTitle()).find()).findFirst()
        .map(entry -> new Schedule(entry.getKey(), event.getTitle().strip(), LocalDate.parse(event.getStartDate()), LocalDate.parse(event.getEndDate())));
  }

  private NotificationMessage toMessage(List<Schedule> schedules, LocalDate day, boolean tomorrow) {
    Schedule first = schedules.getFirst();
    String when = tomorrow ? "내일" : "오늘";
    String title = schedules.size() == 1 ? "%s, %s 시작해요".formatted(first.title(), when) : "%s 학사일정 %d개가 시작해요".formatted(when, schedules.size());
    String body = schedules.size() == 1 ? period(first)
        : schedules.stream().map(Schedule::title).collect(Collectors.joining(", "));
    return NotificationMessage.of(NotificationDomain.ACADEMIC, "ACADEMIC_SCHEDULE:" + day + (tomorrow ? ":BEFORE" : ":DAY"), title, body, null);
  }

  private String period(Schedule schedule) {
    return schedule.startsOn().equals(schedule.endsOn()) ? "%s 하루 동안 해요.".formatted(schedule.startsOn().format(DAY))
        : "%s부터 %s까지예요.".formatted(schedule.startsOn().format(DAY), schedule.endsOn().format(DAY));
  }
}
