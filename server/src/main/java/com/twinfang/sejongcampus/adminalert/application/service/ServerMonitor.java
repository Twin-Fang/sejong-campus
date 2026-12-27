package com.twinfang.sejongcampus.adminalert.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.admin.infrastructure.client.ModelClient;
import com.twinfang.sejongcampus.adminalert.core.AdminAlert;
import com.twinfang.sejongcampus.crawl.infrastructure.repository.CrawlRunRepository;
import java.time.Duration;
import java.time.Instant;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/** 오류 로그 없이 조용히 멈추는 것을 찾는다 */
@Component
@RequiredArgsConstructor
class ServerMonitor {

  // 배포하는 동안 잠깐 꺼진 것은 알리지 않는다
  private static final int FAILURES_TO_ALERT = 2;
  private static final Duration CRAWL_GRACE = Duration.ofHours(12);

  private final ModelClient modelClient;
  private final SettingService settingService;
  private final CrawlRunRepository crawlRunRepository;
  private final AdminAlertSender adminAlertSender;

  private int workerFailures;
  private int modelFailures;

  @Async
  @Scheduled(initialDelayString = "PT5M", fixedDelayString = "${app.admin-alert.monitor-delay:PT10M}")
  synchronized void check() {
    boolean workerUp = modelClient.isUp();
    workerFailures = workerUp ? 0 : workerFailures + 1;
    // 워커가 꺼져 있으면 AI 서버는 확인할 수 없다
    modelFailures = !workerUp || !modelClient.getModels().isEmpty() ? 0 : modelFailures + 1;
    if (workerFailures >= FAILURES_TO_ALERT) {
      adminAlertSender.sendUrgent("WORKER_DOWN", new AdminAlert("워커가 응답하지 않아요", "공지 수집, 검색, AI 답변이 멈춰 있어요.", "/admin"));
    }
    if (modelFailures >= FAILURES_TO_ALERT) {
      adminAlertSender.sendUrgent("AI_DOWN", new AdminAlert("AI 서버가 응답하지 않아요", "공지 검색과 개인정보 확인이 멈춰 있어요.", "/admin/settings"));
    }
    if (isCrawlStopped(Instant.now())) {
      adminAlertSender.sendUrgent("CRAWL_STOPPED", new AdminAlert("공지 수집이 멈췄어요", "정해 둔 주기가 지났는데 새로 끝난 수집이 없어요.", "/admin/logs"));
    }
  }

  boolean isCrawlStopped(Instant now) {
    Instant finishedAt = crawlRunRepository.findLatestFinishedAt();
    Duration allowed = Duration.ofHours(settingService.getInt(SettingDefinition.CRAWL_INTERVAL_HOURS)).plus(CRAWL_GRACE);
    return Boolean.parseBoolean(settingService.getText(SettingDefinition.CRAWL_ENABLED))
        && finishedAt != null && finishedAt.plus(allowed).isBefore(now);
  }
}
