package com.twinfang.sejongcampus.promotion.application.dto.response;

import com.twinfang.sejongcampus.promotion.core.PromotionKind;
import com.twinfang.sejongcampus.promotion.core.PromotionStage;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 이벤트 목록의 한 줄. prizes는 경품 이벤트에, credit은 크레딧 이벤트에 있다. mine이 null이면 참여하지 않은 것이다 */
public record PromotionSummaryResponse(UUID id, PromotionKind kind, String title, String description, String imageUrl, PromotionStage stage,
    boolean stopped, boolean soldOut, Instant startsAt, Instant endsAt, Instant announceAt, Instant drawnAt, boolean alarm,
    List<PromotionPrizeResponse> prizes, CreditEventResponse credit, MyPromotionResponse mine) {
}
