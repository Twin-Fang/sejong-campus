package com.twinfang.sejongcampus.adminalert.application.service;

import com.twinfang.sejongcampus.adminalert.core.AdminAlert;
import com.twinfang.sejongcampus.chat.application.service.ChatMessageService.LeaderMessageSaved;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;

@Component
@RequiredArgsConstructor
class LeaderMessageAlerter {

  private final AdminAlertSender adminAlertSender;

  @Async
  @TransactionalEventListener
  void alert(LeaderMessageSaved saved) {
    adminAlertSender.sendUrgent("CLUB_LEADER_MESSAGE",
        new AdminAlert("동아리 회장단이 메시지를 보냈어요", "관리자 화면의 동아리 회장단에서 대화를 확인해 주세요.", "/admin/club-leaders?tab=rooms"));
  }
}
