package com.twinfang.sejongcampus.payment.application.dto.response;

import com.twinfang.sejongcampus.payment.core.CreditProduct;
import com.twinfang.sejongcampus.payment.core.PaymentStatus;
import java.time.Instant;
import java.util.UUID;

// 탈퇴한 학생이면 memberId, name, studentId가 null이다
public record AdminPaymentResponse(UUID id, UUID memberId, String name, String studentId, CreditProduct product, int amount, int credit,
    PaymentStatus status, Instant paidAt, int refundAmount, int refundCredit, String refundBy, Instant refundedAt) {
}
