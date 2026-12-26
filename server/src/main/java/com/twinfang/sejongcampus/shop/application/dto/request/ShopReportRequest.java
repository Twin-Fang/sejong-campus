package com.twinfang.sejongcampus.shop.application.dto.request;

import com.twinfang.sejongcampus.shop.core.ShopReportReason;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record ShopReportRequest(
    @NotNull(message = "무엇이 다른지 골라 주세요.") ShopReportReason reason,
    @Size(max = 200, message = "자세한 내용은 200자까지 쓸 수 있어요.") String detail) {
}
