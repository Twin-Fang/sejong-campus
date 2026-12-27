package com.twinfang.sejongcampus.event.application.dto.response;

import java.time.Instant;

/**
 * 운영진이 보는 신청 현황. notArrived는 당첨됐고 아직 받지 않은 사람, late는 그 가운데 늦은 사람, openSeats는 취소해서 빈 자리다.
 * passable은 지금 넘기기를 누르면 새로 당첨되는 사람 수다
 */
public record EventStatusResponse(Instant serverTime, EventSummaryResponse event, int applied, int received, int notArrived, int waiting,
    int late, int openSeats, int passable) {
}
