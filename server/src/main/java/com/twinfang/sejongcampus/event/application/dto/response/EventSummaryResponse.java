package com.twinfang.sejongcampus.event.application.dto.response;

import com.twinfang.sejongcampus.event.core.EntryEvent;
import com.twinfang.sejongcampus.event.core.EntryMethod;
import com.twinfang.sejongcampus.event.core.EventHostType;
import java.time.Instant;
import java.util.UUID;

/** 목록의 행사. entry는 내가 신청했을 때만 있다 */
public record EventSummaryResponse(UUID id, EventHostType hostType, String hostName, String name, String method, String methodLabel,
    int capacity, String place, Instant opensAt, Instant closesAt, Instant receiveStartsAt, Instant receiveEndsAt, boolean canceled,
    MyEntryResponse entry) {

  public static EventSummaryResponse of(EntryEvent event, EntryMethod method, MyEntryResponse entry) {
    return new EventSummaryResponse(event.id(), event.hostType(), event.hostName(), event.name(), event.method(), method.label(),
        event.capacity(), event.place(), event.opensAt(), event.closesAt(), event.receiveStartsAt(), event.receiveEndsAt(), event.canceled(),
        entry);
  }
}
