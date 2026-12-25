package com.twinfang.sejongcampus.inquiry.application.service;

import com.twinfang.sejongcampus.notification.application.service.NotificationSender;
import com.twinfang.sejongcampus.notification.core.NotificationDomain;
import com.twinfang.sejongcampus.notification.core.NotificationMessage;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;

/** 답변은 학생이 물어본 것의 답이라 알림 설정과 상관없이 늘 알린다. 그래서 켜고 끄는 NotificationKind에 넣지 않는다 */
@Component
@RequiredArgsConstructor
class InquiryAnswerNotifier {

  private static final int MAX_BODY_LENGTH = 100;

  private final NotificationSender notificationSender;

  // 웹과 앱이 같은 주소로 그 문의를 연다
  static String path(UUID inquiryId) {
    return "/me/inquiries/" + inquiryId;
  }

  @Async
  @TransactionalEventListener
  void send(InquiryAnswered answered) {
    String body = answered.answer().replaceAll("\\s+", " ");
    notificationSender.send(answered.memberId(), NotificationMessage.of(NotificationDomain.SERVICE, "INQUIRY:" + answered.inquiryId(),
        "문의에 답변이 왔어요", body.length() > MAX_BODY_LENGTH ? body.substring(0, MAX_BODY_LENGTH) + "…" : body, path(answered.inquiryId())));
  }
}
