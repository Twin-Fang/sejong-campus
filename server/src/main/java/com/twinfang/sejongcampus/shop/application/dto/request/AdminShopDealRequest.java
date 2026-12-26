package com.twinfang.sejongcampus.shop.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import java.util.UUID;

/** accountId는 제휴가 보일 공식 계정이다 */
public record AdminShopDealRequest(@NotNull(message = "어느 단체의 제휴인지 골라 주세요.") UUID accountId, @NotNull @Valid ShopDealRequest deal) {
}
