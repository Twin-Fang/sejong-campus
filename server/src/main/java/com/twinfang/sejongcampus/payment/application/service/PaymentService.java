package com.twinfang.sejongcampus.payment.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.credit.application.service.CreditService;
import com.twinfang.sejongcampus.payment.application.dto.request.PaymentConfirmRequest;
import com.twinfang.sejongcampus.payment.application.dto.response.AdminPaymentResponse;
import com.twinfang.sejongcampus.payment.application.dto.response.ChargeResponse;
import com.twinfang.sejongcampus.payment.application.dto.response.ChargeResponse.Product;
import com.twinfang.sejongcampus.payment.application.dto.response.OrderResponse;
import com.twinfang.sejongcampus.payment.application.dto.response.PaymentResponse;
import com.twinfang.sejongcampus.payment.application.dto.response.ProductSalesResponse;
import com.twinfang.sejongcampus.payment.core.CreditProduct;
import com.twinfang.sejongcampus.payment.core.PaymentOrder;
import com.twinfang.sejongcampus.payment.core.PaymentStatus;
import com.twinfang.sejongcampus.payment.infrastructure.client.TossClient;
import com.twinfang.sejongcampus.payment.infrastructure.client.TossClient.Payment;
import com.twinfang.sejongcampus.payment.infrastructure.repository.PaymentOrderRepository;
import java.time.Duration;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

@Slf4j
@Service
@RequiredArgsConstructor
public class PaymentService {

  private static final int PAGE_SIZE = 20;
  private static final String TEST_KEY = "test_";
  // 학생이 직접 환불할 수 있는 기간. 그 뒤에는 관리자가 환불한다
  private static final Duration SELF_REFUND_PERIOD = Duration.ofDays(7);

  private final PaymentOrderRepository orderRepository;
  private final PaymentLedger paymentLedger;
  private final TossClient tossClient;
  private final SettingService settingService;
  private final CreditService creditService;

  public ChargeResponse getCharge(UUID memberId) {
    boolean enabled = isEnabled();
    String recommended = settingService.getText(SettingDefinition.CHARGE_RECOMMENDED);
    List<Product> products = !enabled ? List.of() : Arrays.stream(CreditProduct.values())
        .map(it -> new Product(it, it.getLabel(), settingService.getInt(it.getPrice()), settingService.getInt(it.getCredit()),
            it.getLabel().equals(recommended)))
        .toList();
    int charged = creditService.getChargedBalance(memberId);
    return new ChargeResponse(enabled, clientKey().startsWith(TEST_KEY), products,
        orderRepository.findPaid(memberId).stream().map(order -> toResponse(order, charged)).toList());
  }

  public OrderResponse createOrder(UUID memberId, CreditProduct product) {
    if (!isEnabled()) {
      throw new CustomException(ErrorCode.CHARGE_DISABLED);
    }
    UUID orderId = UUID.randomUUID();
    int amount = settingService.getInt(product.getPrice());
    int credit = settingService.getInt(product.getCredit());
    orderRepository.create(orderId, memberId, product, amount, credit);
    return new OrderResponse(orderId, amount, "크레딧 " + credit + "개", clientKey(), UUID.randomUUID());
  }

  // 주소에 실려 온 금액은 바뀔 수 있어 주문한 금액과 견준다. 결제사에도 주문한 금액을 보낸다
  public void confirm(UUID memberId, PaymentConfirmRequest request) {
    PaymentOrder order = findMine(memberId, request.orderId());
    if (order.amount() != request.amount()) {
      throw new CustomException(ErrorCode.PAYMENT_MISMATCH);
    }
    if (order.status() != PaymentStatus.READY) {
      return;
    }
    // 답을 듣지 못해도 나중에 다시 확인할 수 있게 먼저 남긴다
    orderRepository.savePaymentKey(order.id(), request.paymentKey());
    Payment payment;
    try {
      payment = tossClient.confirm(order, request.paymentKey());
    } catch (CustomException e) {
      // 이미 승인된 주문을 다시 물었을 수 있다
      payment = tossClient.find(order).filter(found -> found.isPaid(order)).orElseThrow(() -> e);
    }
    if (!payment.isPaid(order)) {
      throw new CustomException(ErrorCode.PAYMENT_MISMATCH);
    }
    paymentLedger.settle(order.id(), payment.paymentKey());
  }

  public void refundMine(UUID memberId, UUID orderId) {
    PaymentOrder order = findMine(memberId, orderId);
    if (!isSelfRefundable(order)) {
      throw new CustomException(ErrorCode.NOT_REFUNDABLE);
    }
    refund(orderId, null);
  }

  public void refund(UUID orderId, String admin) {
    cancel(paymentLedger.startRefund(orderId, admin));
  }

  public Page<AdminPaymentResponse> getPayments(int page) {
    return orderRepository.findAllPaid(PageRequest.of(page, PAGE_SIZE));
  }

  public List<ProductSalesResponse> getSales() {
    return orderRepository.sumByProduct();
  }

  // 결제사의 답을 듣지 못한 주문을 다시 확인해 돈과 크레딧을 맞춘다
  @Scheduled(initialDelayString = "PT2M", fixedDelayString = "PT10M")
  public void settleUnknown() {
    OffsetDateTime now = OffsetDateTime.now();
    for (PaymentOrder order : orderRepository.findUnsettled(now.minusDays(2), now.minusMinutes(5))) {
      try {
        if (order.status() == PaymentStatus.REFUNDING) {
          cancel(order);
        } else {
          tossClient.find(order).filter(found -> found.isPaid(order))
              .ifPresent(found -> paymentLedger.settle(order.id(), found.paymentKey()));
        }
      } catch (CustomException e) {
        log.warn("결제를 다시 확인하지 못했습니다: {} {}", order.id(), e.getErrorCode());
      }
    }
  }

  private void cancel(PaymentOrder order) {
    try {
      tossClient.cancel(order);
    } catch (CustomException e) {
      if (e.getErrorCode() != ErrorCode.PAYMENT_REJECTED) {
        throw new CustomException(ErrorCode.REFUND_PENDING);
      }
      // 앞서 취소됐는데 답만 듣지 못했을 수 있다
      if (tossClient.find(order).filter(Payment::isCanceled).isEmpty()) {
        paymentLedger.undoRefund(order.id());
        throw new CustomException(ErrorCode.REFUND_REJECTED);
      }
    }
    paymentLedger.finishRefund(order.id());
  }

  private boolean isSelfRefundable(PaymentOrder order) {
    return order.status() == PaymentStatus.PAID && order.paidAt().isAfter(Instant.now().minus(SELF_REFUND_PERIOD));
  }

  private PaymentResponse toResponse(PaymentOrder order, int charged) {
    int refundable = isSelfRefundable(order) ? PaymentLedger.refundAmount(order, Math.min(order.credit(), charged)) : 0;
    return new PaymentResponse(order.id(), order.product().getLabel(), order.amount(), order.credit(), order.status(), order.paidAt(),
        refundable, order.refundAmount());
  }

  private PaymentOrder findMine(UUID memberId, UUID orderId) {
    return orderRepository.findById(orderId).filter(order -> memberId.equals(order.memberId()))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  // 시험용 키와 실제 키를 섞어 넣으면 결제가 모두 실패하므로 켜지 않는다
  private boolean isEnabled() {
    String secretKey = settingService.getSecret(SettingDefinition.CHARGE_SECRET_KEY).orElse("");
    return Boolean.parseBoolean(settingService.getText(SettingDefinition.CHARGE_ENABLED))
        && !clientKey().isEmpty() && !secretKey.isEmpty() && clientKey().startsWith(TEST_KEY) == secretKey.startsWith(TEST_KEY);
  }

  private String clientKey() {
    return settingService.getText(SettingDefinition.CHARGE_CLIENT_KEY);
  }
}
