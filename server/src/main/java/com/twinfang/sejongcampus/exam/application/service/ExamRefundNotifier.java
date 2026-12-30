package com.twinfang.sejongcampus.exam.application.service;

import com.twinfang.sejongcampus.credit.core.ExamPayment;
import com.twinfang.sejongcampus.credit.core.ExamTakeBack;
import com.twinfang.sejongcampus.exam.infrastructure.repository.ExamRepository.Material;
import com.twinfang.sejongcampus.notification.application.service.NotificationRequested;
import com.twinfang.sejongcampus.notification.core.NotificationKind;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Component;

/** 환불을 요청한 학생과 판매자에게 결과를 알린다. 판매자에게는 누가 환불받았는지 알리지 않는다 */
@Component
@RequiredArgsConstructor
class ExamRefundNotifier {

  private final ApplicationEventPublisher eventPublisher;

  void approved(UUID requestId, Material material, ExamPayment payment) {
    send(payment.buyerId(), "EXAM_REFUND:" + requestId, "족보를 환불했어요",
        "%s · %,d크레딧을 돌려받았어요.".formatted(material.courseName(), payment.paid() + payment.earned()), "/exams/" + material.id());
  }

  void rejected(UUID requestId, Material material, UUID buyerId) {
    send(buyerId, "EXAM_REFUND:" + requestId, "환불 요청을 확인했어요",
        material.courseName() + " · 환불할 이유를 찾지 못해서 환불하지 않았어요.", "/exams/" + material.id());
  }

  // key는 환불 요청이나 삭제한 자료마다 다르다
  void takenBack(String key, Material material, ExamTakeBack takeBack) {
    if (material.sellerId() == null || takeBack.taken() + takeBack.shortage() == 0) {
      return;
    }
    String shortage = "%,d크레딧은 다음 판매 크레딧에서 빼요.".formatted(takeBack.shortage());
    String taken = "%,d크레딧을 회수했어요.".formatted(takeBack.taken());
    send(material.sellerId(), "EXAM_TAKE_BACK:" + key, "내가 올린 족보를 환불했어요", material.courseName() + " · "
        + (takeBack.shortage() == 0 ? taken : takeBack.taken() == 0 ? shortage : taken + " 모자란 " + shortage), "/me#credit");
  }

  private void send(UUID memberId, String key, String title, String body, String path) {
    eventPublisher.publishEvent(new NotificationRequested(memberId, NotificationKind.EXAM_REFUND, key, title, body, path));
  }
}
