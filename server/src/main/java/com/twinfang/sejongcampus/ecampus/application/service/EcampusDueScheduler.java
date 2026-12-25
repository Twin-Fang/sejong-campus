package com.twinfang.sejongcampus.ecampus.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.ecampus.core.DueTask;
import com.twinfang.sejongcampus.ecampus.infrastructure.repository.EcampusCollectRepository;
import com.twinfang.sejongcampus.notification.application.service.NotificationSettingService;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicBoolean;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataAccessException;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** 오전 9시에 3일 전, 하루 전, 당일 마감을 알린다. 9시에 배포하고 있어도 빠뜨리지 않게 몇 시간 동안 확인한다 */
@Slf4j
@Component
@RequiredArgsConstructor
class EcampusDueScheduler {

  private static final String ZONE = "Asia/Seoul";
  private static final ZoneId SEOUL = ZoneId.of(ZONE);
  private static final LocalTime NINE = LocalTime.of(9, 0);
  private static final Set<Long> DAYS_LEFT = Set.of(0L, 1L, 3L);
  private static final int MAX_FAILURES = 3;

  private record Watched(UUID memberId, long courseId) {
  }

  private final EcampusCollectRepository repository;
  private final EcampusCollector ecampusCollector;
  private final EcampusNotifier ecampusNotifier;
  private final NotificationSettingService notificationSettingService;
  private final NotificationRepository notificationRepository;
  private final AtomicBoolean running = new AtomicBoolean();

  @Async
  @Scheduled(cron = "${app.ecampus.due-cron:0 0/10 9-11 * * *}", zone = ZONE)
  void sendDue() {
    LocalDate today = LocalDate.now(SEOUL);
    String key = "COURSE_DUE:" + today;
    if (!running.compareAndSet(false, true)) {
      return;
    }
    try {
      if (!notificationRepository.isFinished(key)) {
        notifyDue(today);
        notificationRepository.finish(key);
      }
    } finally {
      running.set(false);
    }
  }

  private void notifyDue(LocalDate today) {
    Map<UUID, NotificationSetting> settings = notificationSettingService.findReceivers();
    // 그사이 냈거나 다 본 것을 알리지 않게 보내기 직전에 다시 본다. 학교가 답하지 않으면 마지막으로 모은 상태로 알린다
    List<Watched> watched = findDue(today).stream().filter(task -> settings.containsKey(task.memberId()))
        .map(task -> new Watched(task.memberId(), task.courseId())).distinct().toList();
    int failures = 0;
    for (Watched it : watched) {
      try {
        ecampusCollector.collectTasks(it.memberId(), it.courseId());
        failures = 0;
      } catch (CustomException | DataAccessException e) {
        log.warn("마감을 알리기 전에 상태를 다시 보지 못했습니다: {}", e.getClass().getSimpleName());
        if (++failures >= MAX_FAILURES) {
          break;
        }
      }
    }
    List<DueTask> due = findDue(today);
    ecampusNotifier.sendDue(due, today, settings);
    log.info("과목 마감 알림을 보냈습니다: 할 일 {}개", due.size());
  }

  private List<DueTask> findDue(LocalDate today) {
    Instant now = Instant.now(), nine = today.atTime(NINE).atZone(SEOUL).toInstant();
    // 오늘 9시 전에 끝나는 것은 어제 하루 전 알림으로 알렸다
    return repository.findDue(now.isAfter(nine) ? now : nine, today.plusDays(4).atStartOfDay(SEOUL).toInstant()).stream()
        .filter(task -> DAYS_LEFT.contains(ChronoUnit.DAYS.between(today, EcampusNotifier.dueDay(task)))).toList();
  }
}
