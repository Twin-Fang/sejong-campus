package com.twinfang.sejongcampus.payment.application.dto.request;

import com.twinfang.sejongcampus.payment.core.CreditProduct;
import jakarta.validation.constraints.NotNull;

public record OrderRequest(@NotNull CreditProduct product) {
}
