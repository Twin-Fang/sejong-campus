package com.twinfang.sejongcampus.payment.application.service;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.payment.core.PaymentOrder;
import com.twinfang.sejongcampus.payment.core.PaymentStatus;
import com.twinfang.sejongcampus.payment.infrastructure.repository.PaymentOrderRepository;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

// 주문 상태와 크레딧을 함께 바꾼다. 결제사를 부르는 동안 DB를 잡지 않도록 PaymentService와 나눴다
@Service
@RequiredArgsConstructor
@Transactional
public class PaymentLedger {

  private final PaymentOrderRepository orderRepository;
  private final CreditService creditService;
  private final MemberRepository memberRepository;
  private final AdminActionRepository adminActionRepository;

  // 여러 번 불러도 크레딧은 한 번만 준다
  public void settle(UUID orderId, String paymentKey) {
    PaymentOrder order = lock(orderId);
    if (order.status() != PaymentStatus.READY) {
      return;
    }
    orderRepository.markPaid(orderId, paymentKey);
    // 결제하는 사이에 탈퇴했으면 줄 지갑이 없다. 기록은 남아 관리자가 환불할 수 있다
    if (order.memberId() != null) {
      creditService.charge(order.memberId(), order.credit(), order.product().getLabel());
    }
  }

  // 크레딧을 먼저 빼야 환불하는 동안 쓰지 못한다. 쓰지 않은 만큼만 돌려준다
  public PaymentOrder startRefund(UUID orderId, String refundBy) {
    PaymentOrder order = lock(orderId);
    if (order.status() != PaymentStatus.PAID) {
      throw new CustomException(ErrorCode.NOT_REFUNDABLE);
    }
    int credit = order.memberId() == null ? order.credit()
        : creditService.takeCharged(order.memberId(), order.credit(), order.product().getLabel());
    int amount = refundAmount(order, credit);
    if (amount == 0) {
      throw new CustomException(ErrorCode.NOT_REFUNDABLE);
    }
    orderRepository.startRefund(orderId, amount, credit, refundBy);
    return orderRepository.findById(orderId).orElseThrow();
  }

  public void finishRefund(UUID orderId) {
    PaymentOrder order = lock(orderId);
    if (order.status() != PaymentStatus.REFUNDING) {
      return;
    }
    orderRepository.finishRefund(orderId);
    // 학생이 직접 환불했으면 비어 있다
    if (order.refundBy() != null) {
      String studentId = order.memberId() == null ? "" : memberRepository.findById(order.memberId()).orElseThrow().getStudentId();
      adminActionRepository.insert(order.refundBy(), AdminActionType.PAYMENT_REFUND, studentId,
          "%s · %d원".formatted(order.product().getLabel(), order.refundAmount()));
    }
  }

  // 결제사가 취소를 거절했으면 뺀 크레딧을 돌려놓는다
  public void undoRefund(UUID orderId) {
    PaymentOrder order = lock(orderId);
    if (order.status() != PaymentStatus.REFUNDING) {
      return;
    }
    orderRepository.undoRefund(orderId);
    if (order.memberId() != null) {
      creditService.charge(order.memberId(), order.refundCredit(), order.product().getLabel());
    }
  }

  static int refundAmount(PaymentOrder order, int credit) {
    return (int) ((long) order.amount() * credit / order.credit());
  }

  private PaymentOrder lock(UUID orderId) {
    return orderRepository.findForUpdate(orderId).orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }
}
