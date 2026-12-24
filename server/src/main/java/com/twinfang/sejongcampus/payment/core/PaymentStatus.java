package com.twinfang.sejongcampus.payment.core;

// REFUNDING은 크레딧을 뺐지만 결제사의 취소 결과를 아직 모르는 상태다
public enum PaymentStatus {
  READY, PAID, REFUNDING, REFUNDED
}
