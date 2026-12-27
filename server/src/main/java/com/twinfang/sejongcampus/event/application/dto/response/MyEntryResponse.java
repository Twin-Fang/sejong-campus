package com.twinfang.sejongcampus.event.application.dto.response;

import com.twinfang.sejongcampus.event.core.EntryEvent;
import com.twinfang.sejongcampus.event.core.EntryState;
import com.twinfang.sejongcampus.event.core.EntryStatus;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository.MyEntry;
import java.time.Instant;

/** 내 신청. receiveBy는 이때까지 오지 않으면 다음 순번에게 넘어갈 수 있다는 뜻이고 당첨됐을 때만 있다 */
public record MyEntryResponse(EntryState state, int number, Integer waitingOrder, Instant receiveBy, Instant receivedAt) {

  public static MyEntryResponse of(EntryEvent event, MyEntry entry) {
    return entry == null ? null : new MyEntryResponse(EntryState.of(entry.status(), entry.rank()), entry.number(), entry.waitingOrder(),
        entry.status() == EntryStatus.WON ? event.receiveBy(entry.promotedAt()) : null, entry.receivedAt());
  }
}
