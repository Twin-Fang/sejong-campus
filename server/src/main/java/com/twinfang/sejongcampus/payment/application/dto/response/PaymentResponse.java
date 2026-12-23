package com.twinfang.sejongcampus.payment.application.dto.response;

import com.twinfang.sejongcampus.payment.core.PaymentStatus;
import java.time.Instant;
import java.util.UUID;

// refundableAmount는 지금 환불하면 돌려받는 돈이다. 환불할 수 없으면 0이다
public record PaymentResponse(UUID id, String label, int amount, int credit, PaymentStatus status, Instant paidAt, int refundableAmount,
    int refundAmount) {
}
