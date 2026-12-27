package com.twinfang.sejongcampus.shop.application.dto.response;

import com.twinfang.sejongcampus.shop.core.ShopRequestState;
import java.time.Instant;
import java.util.UUID;

/**
 * 추천 맛집으로 등록해 달라는 요청. review는 차단했거나 숨겼거나 끝난 요청이면 null이다(내 것은 준다).
 * closedReason은 내 요청을 관리자가 내렸을 때만 있다. 누가 추천했는지는 주지 않는다
 */
public record ShopRequestResponse(UUID id, ShopResponse shop, ShopReviewResponse review, int votes, int required, boolean voted, boolean mine,
    ShopRequestState state, String closedReason, Instant expiresAt) {
}
