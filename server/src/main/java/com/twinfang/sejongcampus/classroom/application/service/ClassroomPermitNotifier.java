package com.twinfang.sejongcampus.classroom.application.service;

import com.twinfang.sejongcampus.classroom.infrastructure.repository.ClassroomReservationRepository;
import com.twinfang.sejongcampus.classroom.infrastructure.repository.ClassroomReservationRepository.Upcoming;
import com.twinfang.sejongcampus.notification.application.service.NotificationSender;
import com.twinfang.sejongcampus.notification.application.service.NotificationSettingService;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** 강의실을 사용하는 날 아침에 사용허가서를 챙기라고 한 번 알린다. 알린 예약은 지우고, 서버가 둘이어도 알림의 key가 같아 한 번만 간다 */
@Slf4j
@Component
@RequiredArgsConstructor
class ClassroomPermitNotifier {

  private static final String ZONE = "Asia/Seoul";
  private static final ZoneId SEOUL = ZoneId.of(ZONE);
  private static final LocalTime NINE = LocalTime.of(9, 0);
  // 학교에 오는 길에 받으면 늦으므로, 일찍 시작하는 예약은 시작하기 두 시간 전에 알린다
  private static final int HOURS_BEFORE = 2;

  private final ClassroomReservationRepository reservationRepository;
  private final ClassroomService classroomService;
  private final NotificationSettingService notificationSettingService;
  private final NotificationSender notificationSender;
  private final AtomicBoolean running = new AtomicBoolean();

  // 학교는 07:00부터 빌려준다. 학교를 기다리는 동안 다른 예약 작업이 밀리지 않게 따로 돌린다
  @Async
  @Scheduled(cron = "${app.classroom.permit-cron:0 0/10 5-11 * * *}", zone = ZONE)
  void sendToday() {
    if (!running.compareAndSet(false, true)) {
      return;
    }
    try {
      notifyDue(LocalDateTime.now(SEOUL));
    } finally {
      running.set(false);
    }
  }

  void notifyDue(LocalDateTime now) {
    LocalDate today = now.toLocalDate();
    reservationRepository.deleteBefore(today);
    List<UUID> due = findToday(now).entrySet().stream()
        .filter(it -> !now.toLocalTime().isBefore(sendAt(it.getValue().getFirst()))).map(Map.Entry::getKey).toList();
    if (due.isEmpty()) {
      return;
    }
    Map<UUID, NotificationSetting> settings = notificationSettingService.findReceivers();
    due.stream().filter(id -> settings.containsKey(id) && settings.get(id).isOn(NotificationKind.CLASSROOM_PERMIT))
        .forEach(classroomService::removeCanceled);
    Map<UUID, List<Upcoming>> remaining = findToday(now);
    due.forEach(memberId -> {
      if (remaining.containsKey(memberId) && settings.containsKey(memberId) && settings.get(memberId).isOn(NotificationKind.CLASSROOM_PERMIT)) {
        send(memberId, today, remaining.get(memberId));
      }
      reservationRepository.delete(memberId, today);
    });
    log.info("강의실을 사용하는 날의 알림을 처리했습니다: {}명", due.size());
  }

  // 이미 시작한 예약은 알려도 늦었다
  private Map<UUID, List<Upcoming>> findToday(LocalDateTime now) {
    return reservationRepository.findByDate(now.toLocalDate()).stream().filter(it -> it.startTime().isAfter(now.toLocalTime()))
        .collect(Collectors.groupingBy(Upcoming::memberId));
  }

  private static LocalTime sendAt(Upcoming first) {
    LocalTime early = first.startTime().minusHours(HOURS_BEFORE);
    return early.isBefore(NINE) ? early : NINE;
  }

  private void send(UUID memberId, LocalDate today, List<Upcoming> reservations) {
    Upcoming first = reservations.getFirst();
    String more = reservations.size() == 1 ? "" : " 외 %d건".formatted(reservations.size() - 1);
    notificationSender.send(memberId, NotificationMessage.of(NotificationKind.CLASSROOM_PERMIT.getDomain(), "CLASSROOM_PERMIT:" + today,
        "오늘은 사용허가서를 꼭 가져가 주세요",
        "%s%s · %s~%s%s".formatted(first.building(), first.room().isEmpty() ? "" : " " + first.room() + "호", first.startTime(), first.endTime(), more),
        "/classrooms/reservations"));
  }
}
