package com.twinfang.sejongcampus.shop.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;
import java.util.List;

public record ShopDealsRequest(@NotEmpty @Size(max = 50, message = "한 번에 50곳까지 올릴 수 있어요.") List<@Valid ShopDealRequest> deals) {
}
