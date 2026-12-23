package com.twinfang.sejongcampus.payment.core;

import java.time.Instant;
import java.util.UUID;

// 회원이 탈퇴했으면 memberId가 null이다
public record PaymentOrder(UUID id, UUID memberId, CreditProduct product, int amount, int credit, PaymentStatus status, String paymentKey,
    Instant createdAt, Instant paidAt, int refundAmount, int refundCredit, UUID refundKey, String refundBy, Instant refundedAt) {
}
