package com.twinfang.sejongcampus.study.application.service;

import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudySessionRepository;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudySessionRepository.Reminder;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 끄는 것을 잊은 타이머를 한도 10분 전에 알리고 한도에서 끝낸다 */
@Component
@RequiredArgsConstructor
class StudyLimitScheduler {

  private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HH:mm").withZone(ZoneId.of("Asia/Seoul"));

  private final StudySessionRepository sessionRepository;
  private final ApplicationEventPublisher eventPublisher;

  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT1M")
  @Transactional
  public void remind() {
    sessionRepository.takeReminders().forEach(this::remind);
  }

  @Scheduled(initialDelayString = "PT1M", fixedDelayString = "PT1M")
  @Transactional
  public void endOverdue() {
    sessionRepository.endAllOverdue();
  }

  // 계속하기를 누른 뒤에는 다시 알리게 key에 확인한 때를 넣는다
  private void remind(Reminder reminder) {
    eventPublisher.publishEvent(new NotificationRequested(reminder.memberId(), NotificationKind.STUDY_TIMER,
        "STUDY_LIMIT:" + reminder.id() + ":" + reminder.confirmedAt().getEpochSecond(), "아직 공부 중이에요?",
        "계속하려면 눌러 주세요. 누르지 않으면 " + TIME.format(reminder.limitAt()) + "에 끝나요.", "/study-timer"));
  }
}
