package com.twinfang.sejongcampus.adminalert.application.service;

import com.twinfang.sejongcampus.adminalert.core.AdminAlert;
import com.twinfang.sejongcampus.exam.application.service.ExamService.ReuploadBlocked;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;

@Component
@RequiredArgsConstructor
class ExamBlockAlerter {

  private final AdminAlertSender adminAlertSender;

  @Async
  @TransactionalEventListener
  void alert(ReuploadBlocked blocked) {
    adminAlertSender.sendUrgent("EXAM_REUPLOAD",
        new AdminAlert("이미 있는 족보를 다시 올리려고 했어요", "올리기를 막았어요. 관리자 화면의 족보 신고에서 확인해 주세요.", "/admin/exams?tab=blocks"));
  }
}
