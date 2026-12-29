package com.twinfang.sejongcampus.adminalert.application.service;

import com.twinfang.sejongcampus.adminalert.core.AdminAlert;
import com.twinfang.sejongcampus.chat.application.service.ChatMessageService.SupportReplySaved;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;

@Component
@RequiredArgsConstructor
class SupportReplyAlerter {

  private final AdminAlertSender adminAlertSender;

  @Async
  @TransactionalEventListener
  void alert(SupportReplySaved saved) {
    adminAlertSender.sendUrgent("SUPPORT_REPLY",
        new AdminAlert("학생이 답장을 보냈어요", "관리자 화면의 학생 메시지에서 대화를 확인해 주세요.", "/admin/support"));
  }
}
