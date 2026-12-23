package com.twinfang.sejongcampus.payment.application.dto.response;

import com.twinfang.sejongcampus.payment.core.CreditProduct;
import java.util.List;

// 충전을 꺼 두었으면 enabled가 false이고 products가 비어 있다. test면 실제로 돈이 나가지 않는다
public record ChargeResponse(boolean enabled, boolean test, List<Product> products, List<PaymentResponse> payments) {

  public record Product(CreditProduct code, String label, int price, int credit, boolean recommended) {
  }
}
