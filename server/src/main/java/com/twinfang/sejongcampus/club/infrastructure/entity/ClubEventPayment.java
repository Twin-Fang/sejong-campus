package com.twinfang.sejongcampus.club.infrastructure.entity;

import com.twinfang.sejongcampus.club.core.ClubPaymentStatus;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 참가비 기록. id는 신청과 같고, 탈퇴하면 memberId와 reason이 비고 나머지는 남는다. reason은 캡처를 다시 올려야 하는 까닭이다 */
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class ClubEventPayment {

  @Id
  private UUID id;

  @Column(nullable = false, updatable = false)
  private UUID eventId;

  // 탈퇴로 비는 것을 덮어쓰지 않는다
  @Column(updatable = false)
  private UUID memberId;

  @Column(nullable = false, updatable = false)
  private String name;

  @Column(nullable = false, updatable = false)
  private int amount;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false)
  private ClubPaymentStatus status;

  private String reason;

  private Instant confirmedAt;

  public ClubEventPayment(UUID id, UUID eventId, UUID memberId, String name, int amount) {
    this.id = id;
    this.eventId = eventId;
    this.memberId = memberId;
    this.name = name;
    this.amount = amount;
    this.status = ClubPaymentStatus.UNPAID;
  }

  /** 확인하기 전으로 둔다. 캡처가 없으면 내지 않은 것으로 본다 */
  public void await(boolean hasReceipt) {
    change(hasReceipt ? ClubPaymentStatus.WAITING : ClubPaymentStatus.UNPAID, null);
  }

  public void confirm() {
    change(ClubPaymentStatus.PAID, null);
    this.confirmedAt = Instant.now();
  }

  public void askAgain(String reason) {
    change(ClubPaymentStatus.AGAIN, reason);
  }

  public boolean isPaid() {
    return status == ClubPaymentStatus.PAID;
  }

  private void change(ClubPaymentStatus status, String reason) {
    this.status = status;
    this.reason = reason;
    this.confirmedAt = null;
  }
}
