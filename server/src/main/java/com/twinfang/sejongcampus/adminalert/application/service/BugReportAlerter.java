package com.twinfang.sejongcampus.adminalert.application.service;

import com.twinfang.sejongcampus.adminalert.core.AdminAlert;
import com.twinfang.sejongcampus.inquiry.application.service.BugReported;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;

@Component
@RequiredArgsConstructor
class BugReportAlerter {

  private final AdminAlertSender adminAlertSender;

  @Async
  @TransactionalEventListener
  void alert(BugReported reported) {
    adminAlertSender.sendUrgent("BUG_REPORT", new AdminAlert("오류 제보가 왔어요", "관리자 화면의 문의에서 내용을 확인해 주세요.", "/admin/inquiries",
        "/admin/inquiries/" + reported.inquiryId()));
  }
}
