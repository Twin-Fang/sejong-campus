package com.twinfang.sejongcampus.adminalert.application.service;

import com.twinfang.sejongcampus.adminalert.core.AdminAlert;
import com.twinfang.sejongcampus.common.infrastructure.client.SchoolPaused;
import lombok.RequiredArgsConstructor;
import org.springframework.context.event.EventListener;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
class SchoolPausedAlerter {

  private final AdminAlertSender adminAlertSender;

  @Async
  @EventListener
  void alert(SchoolPaused paused) {
    adminAlertSender.sendUrgent("SCHOOL_PAUSED:" + paused.host(), new AdminAlert("학교 요청을 잠시 멈췄어요",
        paused.host() + "에서 요청을 막았거나 답하지 않아요. 5분 뒤에 다시 보내요.", "/admin/logs"));
  }
}
