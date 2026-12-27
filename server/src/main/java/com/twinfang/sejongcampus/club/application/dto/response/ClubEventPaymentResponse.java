package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubPaymentStatus;
import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventPayment;
import java.time.Instant;
import java.util.UUID;

/** receiptId는 송금 캡처의 파일이고 올리지 않았으면 null이다 */
public record ClubEventPaymentResponse(ClubPaymentStatus status, int amount, String reason, Instant confirmedAt, UUID receiptId) {

  public static ClubEventPaymentResponse of(ClubEventPayment payment, UUID receiptId) {
    return new ClubEventPaymentResponse(payment.getStatus(), payment.getAmount(), payment.getReason(), payment.getConfirmedAt(), receiptId);
  }
}
