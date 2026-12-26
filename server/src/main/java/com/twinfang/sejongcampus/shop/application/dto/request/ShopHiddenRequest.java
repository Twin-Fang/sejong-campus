package com.twinfang.sejongcampus.shop.application.dto.request;

import jakarta.validation.constraints.Size;

/** reason이 비어 있으면 다시 보이게 한다 */
public record ShopHiddenRequest(@Size(max = 200, message = "까닭은 200자까지 쓸 수 있어요.") String reason) {
}
