package com.twinfang.sejongcampus.shop.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ShopAreaRequest(
    @NotBlank(message = "구역 이름을 적어 주세요.") @Size(max = 20, message = "구역 이름은 20자까지 쓸 수 있어요.") String name,
    boolean hidden) {
}
