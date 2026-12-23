package com.twinfang.sejongcampus.payment.application.controller;

import com.twinfang.sejongcampus.payment.application.dto.request.OrderRequest;
import com.twinfang.sejongcampus.payment.application.dto.request.PaymentConfirmRequest;
import com.twinfang.sejongcampus.payment.application.dto.response.ChargeResponse;
import com.twinfang.sejongcampus.payment.application.dto.response.OrderResponse;
import com.twinfang.sejongcampus.payment.application.service.PaymentService;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/payments")
@RequiredArgsConstructor
public class PaymentController {

  private final PaymentService paymentService;

  @GetMapping
  public ChargeResponse getCharge(@AuthenticationPrincipal Jwt jwt) {
    return paymentService.getCharge(memberId(jwt));
  }

  @PostMapping("/orders")
  @ResponseStatus(HttpStatus.CREATED)
  public OrderResponse createOrder(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody OrderRequest request) {
    return paymentService.createOrder(memberId(jwt), request.product());
  }

  @PostMapping("/confirm")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void confirm(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody PaymentConfirmRequest request) {
    paymentService.confirm(memberId(jwt), request);
  }

  @PostMapping("/{id}/refund")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void refund(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    paymentService.refundMine(memberId(jwt), id);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
