package com.twinfang.sejongcampus.payment.application.controller;

import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.payment.application.dto.response.AdminPaymentResponse;
import com.twinfang.sejongcampus.payment.application.dto.response.ProductSalesResponse;
import com.twinfang.sejongcampus.payment.application.service.PaymentService;
import jakarta.validation.constraints.Min;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.web.PagedModel;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/payments")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.PAYMENT_VIEW)
public class AdminPaymentController {

  private final PaymentService paymentService;
  private final AdminAuthService adminAuthService;

  @GetMapping
  public PagedModel<AdminPaymentResponse> getPayments(@RequestParam(defaultValue = "0") @Min(0) int page) {
    return new PagedModel<>(paymentService.getPayments(page));
  }

  @GetMapping("/sales")
  public List<ProductSalesResponse> getSales() {
    return paymentService.getSales();
  }

  @PostMapping("/{id}/refund")
  @AdminAccess(AdminPermission.PAYMENT_REFUND)
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void refund(@PathVariable UUID id, @AuthenticationPrincipal Jwt jwt) {
    paymentService.refund(id, adminAuthService.displayName(jwt.getSubject()));
  }
}
