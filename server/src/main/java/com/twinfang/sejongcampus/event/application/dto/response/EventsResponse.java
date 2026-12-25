package com.twinfang.sejongcampus.event.application.dto.response;

import java.time.Instant;
import java.util.List;

/** available은 아직 신청하지 않은 행사, mine은 신청했고 끝나지 않은 행사다 */
public record EventsResponse(Instant serverTime, List<EventSummaryResponse> available, List<EventSummaryResponse> mine) {
}
