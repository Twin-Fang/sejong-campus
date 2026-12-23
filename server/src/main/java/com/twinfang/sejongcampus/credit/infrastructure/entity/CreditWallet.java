package com.twinfang.sejongcampus.credit.infrastructure.entity;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

// 만들 때는 on conflict 쿼리를 쓰고, 잔액은 행을 잠근 뒤에만 바꾼다
@Entity
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class CreditWallet {

  @Id
  private UUID memberId;

  // 결제로 산 크레딧
  private int paid;

  // 활동으로 받은 크레딧
  private int earned;

  public int balance() {
    return paid + earned;
  }

  public void change(int paidAmount, int earnedAmount) {
    paid = Math.addExact(paid, paidAmount);
    earned = Math.addExact(earned, earnedAmount);
  }
}
