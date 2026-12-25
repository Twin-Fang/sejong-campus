package com.twinfang.sejongcampus.notification.application.service;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.notice.application.dto.response.UpcomingNoticeResponse;
import com.twinfang.sejongcampus.notice.core.ExternalSources;
import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import com.twinfang.sejongcampus.notice.infrastructure.repository.NoticeRepository;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.notification.infrastructure.entity.NotificationSetting;
import com.twinfang.sejongcampus.notification.infrastructure.repository.NotificationRepository;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Consumer;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

// 정각에 서버를 배포하고 있어도 빠뜨리지 않게 몇 시간 동안 10분마다 확인하고, 끝낸 발송은 다시 하지 않는다
@Slf4j
@Component
@RequiredArgsConstructor
public class NotificationScheduler {

  private static final String ZONE = "Asia/Seoul";
  private static final ZoneId SEOUL = ZoneId.of(ZONE);
  private static final LocalTime EVENING = LocalTime.of(18, 0);
  // 올라온 지 이보다 오래된 글은 뒤늦게 수집한 것이다
  private static final int RECENT_DAYS = 3;
  private static final int KEEP_DAYS = 30;

  private final NotificationRepository notificationRepository;
  private final NotificationSettingService notificationSettingService;
  private final MemberRepository memberRepository;
  private final NoticeRepository noticeRepository;
  private final SavedDeadlineNotifier savedDeadlineNotifier;
  private final ClubRecruitNotifier clubRecruitNotifier;
  private final ClubEventNotifier clubEventNotifier;
  private final AcademicScheduleNotifier academicScheduleNotifier;
  private final NewNoticeNotifier newNoticeNotifier;
  private final ExternalRecommendationNotifier externalRecommendationNotifier;
  private final UpcomingNoticeNotifier upcomingNoticeNotifier;

  @Scheduled(cron = "${app.notification.morning-cron:0 0/10 9-11 * * *}", zone = ZONE)
  public void sendMorning() {
    LocalDate today = LocalDate.now(SEOUL);
    runOnce("MORNING:" + today, settings -> {
      savedDeadlineNotifier.notifyClosing(today, settings);
      savedDeadlineNotifier.notifyChanged(today, today + ":MORNING", settings);
      clubRecruitNotifier.notifyRecruits(today, settings);
      academicScheduleNotifier.notifyStarting(today, false, settings);
    });
  }

  @Scheduled(cron = "${app.notification.evening-cron:0 0/10 18-20 * * *}", zone = ZONE)
  public void sendEvening() {
    LocalDate today = LocalDate.now(SEOUL);
    runOnce("EVENING:" + today, settings -> {
      savedDeadlineNotifier.notifyChanged(today, today + ":EVENING", settings);
      academicScheduleNotifier.notifyStarting(today.plusDays(1), true, settings);
      clubEventNotifier.notifyStarting(today.plusDays(1), settings);
      sendNews(today, settings);
      notificationRepository.deleteOld(KEEP_DAYS);
    });
  }

  private void runOnce(String key, Consumer<Map<UUID, NotificationSetting>> job) {
    if (notificationRepository.isFinished(key)) {
      return;
    }
    Map<UUID, NotificationSetting> settings = notificationSettingService.findReceivers();
    job.accept(settings);
    notificationRepository.finish(key);
    log.info("예약 알림을 보냈습니다: {} (대상 {}명)", key, settings.size());
  }

  private void sendNews(LocalDate today, Map<UUID, NotificationSetting> settings) {
    Instant until = today.atTime(EVENING).atZone(SEOUL).toInstant();
    Instant from = today.minusDays(1).atTime(EVENING).atZone(SEOUL).toInstant();
    Map<Boolean, List<Notice>> arrived = noticeRepository.findArrived(from, until, today.minusDays(RECENT_DAYS)).stream()
        .collect(Collectors.partitioningBy(notice -> ExternalSources.NAMES.contains(notice.getSource())));
    List<Notice> campus = arrived.get(false);
    List<Notice> external = arrived.get(true);
    Map<UUID, AnalysisResult> analyses = newNoticeNotifier.findAnalyses(campus);
    List<UpcomingNoticeResponse> upcoming = upcomingNoticeNotifier.findToNotify(today);
    if (!upcoming.isEmpty()) {
      upcomingNoticeNotifier.send(settings.values().stream().filter(setting -> setting.isOn(NotificationKind.UPCOMING_NOTICE))
          .map(NotificationSetting::getMemberId).toList(), upcoming, today);
    }
    memberRepository.findAllById(settings.keySet()).forEach(member -> {
      NotificationSetting setting = settings.get(member.getId());
      try {
        newNoticeNotifier.send(member, setting, campus, analyses, today);
        externalRecommendationNotifier.send(member.getId(), setting, external, today);
      } catch (RuntimeException e) {
        // 한 학생에게서 난 오류로 다른 학생의 알림까지 멈추지 않게 한다
        log.error("한 학생에게 알림을 보내지 못했습니다", e);
      }
    });
  }
}
