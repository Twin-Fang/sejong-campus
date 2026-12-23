package com.twinfang.sejongcampus.market.application.dto.request;

import com.twinfang.sejongcampus.market.core.SaleStatus;
import jakarta.validation.constraints.NotNull;

public record SaleStatusRequest(@NotNull(message = "거래 상태를 골라 주세요.") SaleStatus status) {
}
