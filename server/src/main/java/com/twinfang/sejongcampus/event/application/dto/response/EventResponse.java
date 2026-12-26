package com.twinfang.sejongcampus.event.application.dto.response;

import com.twinfang.sejongcampus.event.core.Eligibility;
import com.twinfang.sejongcampus.event.core.EntryEvent;
import com.twinfang.sejongcampus.event.core.EntryMethod;
import com.twinfang.sejongcampus.event.core.EventHostType;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 행사 화면. 화면은 serverTime으로 여는 시각까지의 시간을 맞춘다.
 * receiveBy는 이때까지 오지 않으면 다음 순번에게 넘길 수 있다는 뜻이다. departments가 비어 있으면 모든 학과다.
 * resultAt은 늦어도 이때까지 결과를 알린다는 뜻이고, 신청하는 순간 정하는 방식이면 null이다. applicantCount는 마감한 뒤 정하는 방식에서 정한 뒤에 있다
 */
public record EventResponse(Instant serverTime, UUID id, EventHostType hostType, UUID hostId, String hostName, String name, String description,
    String method, String methodLabel, int capacity, String place, Instant opensAt, Instant closesAt, Instant receiveStartsAt,
    Instant receiveEndsAt, Integer lateMinutes, Instant receiveBy, boolean leaveAllowed, List<String> departments, Instant resultAt,
    boolean decided, Integer applicantCount, boolean canceled, Eligibility eligibility, boolean alarm, MyEntryResponse entry) {

  private static final Duration RESULT_WITHIN = Duration.ofMinutes(5);

  public static EventResponse of(EntryEvent event, EntryMethod method, Eligibility eligibility, boolean alarm, MyEntryResponse entry) {
    return new EventResponse(Instant.now(), event.id(), event.hostType(), event.hostId(), event.hostName(), event.name(), event.description(),
        event.method(), method.label(), event.capacity(), event.place(), event.opensAt(), event.closesAt(), event.receiveStartsAt(),
        event.receiveEndsAt(), event.lateMinutes(), event.receiveBy(null), event.leaveAllowed(), event.departments(),
        method.immediate() ? null : event.closesAt().plus(RESULT_WITHIN), method.immediate() || event.decidedAt() != null,
        event.applicantCount(), event.canceled(), eligibility, alarm, entry);
  }
}
