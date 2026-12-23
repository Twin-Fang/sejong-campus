package com.twinfang.sejongcampus.credit.infrastructure.entity;

import com.twinfang.sejongcampus.common.infrastructure.persistence.BaseEntity;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;

// 쓰거나 회수한 양은 음수다. balance는 바뀐 뒤의 잔액이다
@Entity
@Getter
@AllArgsConstructor
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class CreditHistory extends BaseEntity {

  @Column(nullable = false, updatable = false)
  private UUID memberId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, updatable = false)
  private CreditHistoryType type;

  @Column(updatable = false)
  private int paidAmount;

  @Column(updatable = false)
  private int earnedAmount;

  @Column(updatable = false)
  private int balance;

  @Column(updatable = false)
  private String reason;

  @Column(updatable = false)
  private String handledBy;
}
