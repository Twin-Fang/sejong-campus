package com.twinfang.sejongcampus.payment.application.dto.response;

import java.util.UUID;

public record OrderResponse(UUID orderId, int amount, String orderName, String clientKey, UUID customerKey) {
}
