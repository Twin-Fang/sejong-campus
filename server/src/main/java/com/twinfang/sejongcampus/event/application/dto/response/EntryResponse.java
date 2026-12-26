package com.twinfang.sejongcampus.event.application.dto.response;

import com.twinfang.sejongcampus.event.core.EntryState;
import java.time.Instant;

/**
 * 신청한 결과. 전에 신청한 사람이면 repeated이고 state가 비어 있다. 그사이 취소하거나 넘어갔을 수 있어 행사를 다시 읽어 확인한다.
 * waitingOrder는 다음 순번에서 몇 번째인지다
 */
public record EntryResponse(Instant serverTime, int number, EntryState state, Integer waitingOrder, boolean repeated) {
}
