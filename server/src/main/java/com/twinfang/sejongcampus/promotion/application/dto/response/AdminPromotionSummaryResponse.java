package com.twinfang.sejongcampus.promotion.application.dto.response;

import com.twinfang.sejongcampus.mission.core.MissionEvent;
import com.twinfang.sejongcampus.promotion.core.PromotionKind;
import com.twinfang.sejongcampus.promotion.core.PromotionStage;
import java.time.Instant;
import java.util.UUID;

/** 관리자 목록의 한 줄. credit은 크레딧 이벤트에만 있고, missing은 모자란 기프티콘의 수다 */
public record AdminPromotionSummaryResponse(UUID id, PromotionKind kind, String title, Instant startsAt, Instant endsAt, PromotionStage stage,
    boolean stopped, boolean soldOut, boolean drawn, int participants, int limit, int alarms, int missing, MissionEvent credit) {
}
