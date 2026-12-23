package com.twinfang.sejongcampus.payment.application.dto.response;

import com.twinfang.sejongcampus.payment.core.CreditProduct;

public record ProductSalesResponse(CreditProduct product, int count, long amount, long refundAmount) {
}
