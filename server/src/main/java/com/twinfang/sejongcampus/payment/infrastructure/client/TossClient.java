package com.twinfang.sejongcampus.payment.infrastructure.client;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.payment.core.PaymentOrder;
import com.twinfang.sejongcampus.payment.infrastructure.properties.TossProperties;
import java.time.Duration;
import java.util.Map;
import java.util.Optional;
import java.util.function.Function;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpHeaders;
import org.springframework.http.client.BufferingClientHttpRequestFactory;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

// 토스페이먼츠 v1 결제 API. 결과를 알 수 없으면(시간 초과, 5xx) PAYMENT_UNAVAILABLE을, 분명히 거절됐으면 PAYMENT_REJECTED를 던진다
@Slf4j
@Component
public class TossClient {

  private static final Duration CONNECT_TIMEOUT = Duration.ofSeconds(5);
  // 카드사 응답이 늦을 수 있어 넉넉히 기다린다
  private static final Duration READ_TIMEOUT = Duration.ofSeconds(60);

  private final RestClient restClient;
  private final SettingService settingService;

  public record Payment(String paymentKey, String orderId, String status, int totalAmount) {

    public boolean isPaid(PaymentOrder order) {
      return "DONE".equals(status) && order.id().toString().equals(orderId) && order.amount() == totalAmount;
    }

    public boolean isCanceled() {
      return "CANCELED".equals(status) || "PARTIAL_CANCELED".equals(status);
    }
  }

  public TossClient(TossProperties properties, SettingService settingService) {
    SimpleClientHttpRequestFactory requestFactory = new SimpleClientHttpRequestFactory();
    requestFactory.setConnectTimeout(CONNECT_TIMEOUT);
    requestFactory.setReadTimeout(READ_TIMEOUT);
    // 본문을 모아 보내야 Content-Length가 붙는다
    this.restClient = RestClient.builder().baseUrl(properties.baseUrl())
        .requestFactory(new BufferingClientHttpRequestFactory(requestFactory)).build();
    this.settingService = settingService;
  }

  // 멱등키가 같으면 다시 불러도 한 번만 승인되고 거절도 그대로 돌아온다. 다시 시도하면 paymentKey가 달라진다
  public Payment confirm(PaymentOrder order, String paymentKey) {
    return call(client -> client.post().uri("/v1/payments/confirm")
        .headers(headers -> authorize(headers, "confirm-" + paymentKey))
        .body(Map.of("paymentKey", paymentKey, "orderId", order.id().toString(), "amount", order.amount()))
        .retrieve().body(Payment.class));
  }

  public Payment cancel(PaymentOrder order) {
    return call(client -> client.post().uri("/v1/payments/{paymentKey}/cancel", order.paymentKey())
        .headers(headers -> authorize(headers, "cancel-" + order.refundKey()))
        .body(Map.of("cancelReason", "크레딧 환불", "cancelAmount", order.refundAmount()))
        .retrieve().body(Payment.class));
  }

  // 결제사에 없는 주문이면 비어 있다
  public Optional<Payment> find(PaymentOrder order) {
    try {
      return Optional.of(call(client -> client.get().uri("/v1/payments/orders/{orderId}", order.id())
          .headers(headers -> authorize(headers, null))
          .retrieve().body(Payment.class)));
    } catch (CustomException e) {
      if (e.getErrorCode() == ErrorCode.PAYMENT_REJECTED) {
        return Optional.empty();
      }
      throw e;
    }
  }

  private Payment call(Function<RestClient, Payment> request) {
    try {
      return request.apply(restClient);
    } catch (HttpClientErrorException e) {
      // 응답에 카드 정보가 섞일 수 있어 상태만 남긴다. 409는 앞의 같은 요청을 처리하는 중이라 결과를 아직 모른다
      log.warn("결제사가 요청을 거절했습니다: {}", e.getStatusCode());
      throw new CustomException(e.getStatusCode().value() == 409 || e.getStatusCode().value() == 429
          ? ErrorCode.PAYMENT_UNAVAILABLE : ErrorCode.PAYMENT_REJECTED);
    } catch (RestClientException e) {
      log.error("결제사의 응답을 받지 못했습니다: {}", e.getClass().getSimpleName());
      throw new CustomException(ErrorCode.PAYMENT_UNAVAILABLE);
    }
  }

  private void authorize(HttpHeaders headers, String idempotencyKey) {
    headers.setBasicAuth(settingService.getSecret(SettingDefinition.CHARGE_SECRET_KEY)
        .orElseThrow(() -> new CustomException(ErrorCode.CHARGE_DISABLED)), "");
    if (idempotencyKey != null) {
      headers.set("Idempotency-Key", idempotencyKey);
    }
  }
}
