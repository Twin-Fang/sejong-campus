package com.twinfang.sejongcampus.promotion.application.dto.response;

import com.twinfang.sejongcampus.promotion.core.PromotionCondition;
import com.twinfang.sejongcampus.promotion.core.PromotionKind;
import com.twinfang.sejongcampus.promotion.core.PromotionStage;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 이벤트 화면. 화면은 serverTime으로 여는 때까지의 시간을 맞춘다. condition이 NONE이 아니면 conditionSince부터 한 것만 센다.
 * result는 추첨을 발표했거나 선착순이 끝난 뒤에 있다. credit은 크레딧 이벤트에만 있다
 */
public record PromotionResponse(Instant serverTime, UUID id, PromotionKind kind, String title, String description, String imageUrl,
    PromotionStage stage, boolean stopped, boolean soldOut, Instant startsAt, Instant endsAt, Instant announceAt, Instant claimBy,
    PromotionCondition condition, Instant conditionSince, boolean conditionMet, boolean alarm, List<PromotionPrizeResponse> prizes,
    MyPromotionResponse mine, PromotionResultResponse result, CreditEventResponse credit) {
}
