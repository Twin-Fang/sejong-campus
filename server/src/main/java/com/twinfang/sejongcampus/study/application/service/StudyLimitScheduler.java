package com.twinfang.sejongcampus.study.application.service;

import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import com.twinfang.sejongcampus.study.core.StudyEndReason;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudySessionRepository.Ended;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudySessionRepository.Reminder;
import com.twinfang.sejongcampus.study.infrastructure.repository.StudySessionRepository;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 끄는 것을 잊은 타이머를 한도 10분 전에 알리고 한도에서 끝낸다. 앱을 나가 돌아오지 않은 타이머도 끝내고 알린다 */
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

  @Scheduled(initialDelayString = "PT5S", fixedDelayString = "PT5S")
  @Transactional
  public void endOverdue() {
    sessionRepository.endAllOverdue().stream().filter(it -> it.endReason() == StudyEndReason.LEFT).forEach(this::notifyLeft);
  }

  private void notifyLeft(Ended ended) {
    eventPublisher.publishEvent(new NotificationRequested(ended.memberId(), NotificationKind.STUDY_TIMER,
        "STUDY_LEFT:" + ended.id() + ":" + ended.leaveNo(), "타이머가 멈췄어요",
        "다른 앱을 써서 " + TIME.format(ended.endedAt()) + "에 멈췄어요. 다시 시작하면 이어서 공부할 수 있어요.", "/study-timer"));
  }

  // 계속하기를 누른 뒤에는 다시 알리게 key에 확인한 때를 넣는다
  private void remind(Reminder reminder) {
    eventPublisher.publishEvent(new NotificationRequested(reminder.memberId(), NotificationKind.STUDY_TIMER,
        "STUDY_LIMIT:" + reminder.id() + ":" + reminder.confirmedAt().getEpochSecond(), "아직 공부 중이에요?",
        "계속하려면 눌러 주세요. 누르지 않으면 " + TIME.format(reminder.limitAt()) + "에 끝나요.", "/study-timer"));
  }
}
