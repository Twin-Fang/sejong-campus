package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.event.core.EntryEvent;
import jakarta.annotation.PreDestroy;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

/**
 * 접수 뒤에서 도는 일. 행사 정보를 메모리에 올리고, 받은 신청을 DB에 모아 쓰고, 마감한 행사의 받을 사람을 정한다.
 * 다른 예약 작업이 오래 걸려도 밀리지 않게 스레드를 따로 둔다
 */
@Slf4j
@Component
@RequiredArgsConstructor
class EntryKeeper {

  private static final Duration TICK = Duration.ofMillis(300);
  private static final Duration REFRESH_INTERVAL = Duration.ofSeconds(5);
  private static final Duration PRESS_WINDOW = Duration.ofSeconds(10);
  static final Duration ALARM_BEFORE = Duration.ofMinutes(10);
  // 마감 직전에 받은 신청이 Redis에 다 들어온 뒤에 정한다
  private static final Duration DECIDE_AFTER = Duration.ofSeconds(10);
  private static final Duration LOG_INTERVAL = Duration.ofMinutes(1);

  private final EntryDesk entryDesk;
  private final EntryWriter entryWriter;
  private final EntryMethods entryMethods;

  private final ScheduledExecutorService executor = Executors.newSingleThreadScheduledExecutor(
      Thread.ofPlatform().name("entry-keeper").daemon().factory());
  private Instant refreshAt = Instant.MIN;
  private Instant forgetAt = Instant.MIN;
  private Instant logAt = Instant.MIN;

  private interface Work {

    void run() throws Exception;
  }

  @EventListener(ApplicationReadyEvent.class)
  void start() {
    executor.scheduleWithFixedDelay(this::tick, 0, TICK.toMillis(), TimeUnit.MILLISECONDS);
  }

  // 받아 둔 신청을 마저 쓰고 끝낸다. 쓰지 못한 것은 Redis에 남아 다음 서버가 쓴다
  @PreDestroy
  void stop() throws InterruptedException {
    executor.shutdown();
    if (executor.awaitTermination(TICK.multipliedBy(10).toMillis(), TimeUnit.MILLISECONDS)) {
      run(() -> entryDesk.getEvents().forEach(event -> entryDesk.save(event.id())));
    }
  }

  private void tick() {
    Instant now = Instant.now();
    if (!now.isBefore(forgetAt)) {
      forgetAt = now.plus(PRESS_WINDOW);
      entryDesk.forgetPresses();
    }
    if (!now.isBefore(refreshAt)) {
      run(() -> {
        entryDesk.refresh();
        refreshAt = now.plus(REFRESH_INTERVAL);
      });
    }
    run(() -> List.copyOf(entryDesk.getEvents()).forEach(event -> run(() -> keep(event, now))));
  }

  private void keep(EntryEvent event, Instant now) throws InterruptedException {
    if (now.isBefore(event.opensAt().minus(ALARM_BEFORE))) {
      return;
    }
    boolean saved = entryDesk.save(event.id());
    if (event.canceled()) {
      return;
    }
    if (event.alarmedAt() == null && now.isBefore(event.opensAt())) {
      entryWriter.alarm(event);
    }
    if (saved && now.isBefore(event.closesAt())) {
      entryDesk.prepare(event);
    }
    if (saved && event.decidedAt() == null && !now.isBefore(event.closesAt().plus(DECIDE_AFTER)) && !entryMethods.get(event.method()).immediate()) {
      entryWriter.decide(event.id());
      entryDesk.refresh();
    }
  }

  // 한 행사에서 난 오류로 다른 행사까지 멈추지 않게 하고, 같은 오류를 돌 때마다 적지 않는다
  private void run(Work work) {
    try {
      work.run();
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
    } catch (Exception e) {
      if (!Instant.now().isBefore(logAt)) {
        logAt = Instant.now().plus(LOG_INTERVAL);
        log.error("행사 접수의 뒷일을 마치지 못했습니다. 곧 다시 합니다", e);
      }
    }
  }
}
