package com.twinfang.sejongcampus.promotion.application.service;

import com.twinfang.sejongcampus.promotion.core.Promotion;
import com.twinfang.sejongcampus.promotion.infrastructure.repository.PromotionRepository;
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
 * 이벤트 뒤에서 도는 일. 선착순을 메모리와 Redis에 준비하고, 발표할 때가 된 추첨을 뽑고, 여는 알림을 보낸다.
 * 다른 예약 작업이 오래 걸려도 밀리지 않게 스레드를 따로 둔다
 */
@Slf4j
@Component
@RequiredArgsConstructor
class PromotionKeeper {

  static final Duration ALARM_BEFORE = Duration.ofMinutes(10);

  private static final Duration TICK = Duration.ofMillis(500);
  private static final Duration REFRESH_INTERVAL = Duration.ofSeconds(5);
  private static final Duration PRESS_WINDOW = Duration.ofSeconds(10);
  private static final Duration LOG_INTERVAL = Duration.ofMinutes(1);

  private final PromotionDesk desk;
  private final PromotionWriter writer;
  private final PromotionRepository promotionRepository;

  private final ScheduledExecutorService executor = Executors.newSingleThreadScheduledExecutor(
      Thread.ofPlatform().name("promotion-keeper").daemon().factory());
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

  // 쓰지 못한 순번은 Redis에 남아 다음 서버가 쓴다
  @PreDestroy
  void stop() {
    executor.shutdown();
  }

  private void tick() {
    Instant now = Instant.now();
    if (!now.isBefore(forgetAt)) {
      forgetAt = now.plus(PRESS_WINDOW);
      desk.forgetPresses();
    }
    if (!now.isBefore(refreshAt)) {
      run(() -> {
        desk.refresh();
        refreshAt = now.plus(REFRESH_INTERVAL);
      });
      run(() -> promotionRepository.findOpening(now.plus(ALARM_BEFORE))
          .forEach(event -> run(() -> writer.alarm(event, !now.isBefore(event.startsAt())))));
    }
    run(() -> promotionRepository.findDrawable().forEach(id -> run(() -> writer.draw(id))));
    run(() -> List.copyOf(desk.getPromotions()).forEach(promotion -> run(() -> keep(promotion, now))));
  }

  private void keep(Promotion promotion, Instant now) throws InterruptedException {
    if (now.isBefore(promotion.startsAt().minus(ALARM_BEFORE))) {
      return;
    }
    desk.save(promotion);
    if (now.isBefore(promotion.endsAt())) {
      desk.prepare(promotion);
    }
  }

  // 한 이벤트에서 난 오류로 다른 이벤트까지 멈추지 않게 하고, 같은 오류를 돌 때마다 적지 않는다
  private void run(Work work) {
    try {
      work.run();
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
    } catch (Exception e) {
      if (!Instant.now().isBefore(logAt)) {
        logAt = Instant.now().plus(LOG_INTERVAL);
        log.error("이벤트의 뒷일을 마치지 못했습니다. 곧 다시 합니다", e);
      }
    }
  }
}
