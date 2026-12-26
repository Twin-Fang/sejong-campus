package com.twinfang.sejongcampus.promotion.application.dto.response;

import java.time.Instant;
import java.util.List;

public record PromotionsResponse(Instant serverTime, List<PromotionSummaryResponse> promotions) {
}
