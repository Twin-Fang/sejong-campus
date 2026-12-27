package com.twinfang.sejongcampus.shop.application.dto.response;

import com.twinfang.sejongcampus.shop.core.ShopRequestState;
import java.time.Instant;
import java.util.UUID;

/** requester는 이름을 가렸어도 실제로 요청한 학생이다 */
public record AdminShopRequestResponse(UUID id, ShopResponse shop, AdminShopResponse.Person requester, String content, int votes, int required,
    ShopRequestState state, String closedReason, Instant createdAt, Instant expiresAt) {
}
