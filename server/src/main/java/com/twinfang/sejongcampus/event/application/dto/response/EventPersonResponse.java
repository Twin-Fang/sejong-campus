package com.twinfang.sejongcampus.event.application.dto.response;

import com.twinfang.sejongcampus.event.core.EntryState;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryRepository.PersonRow;
import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.time.Instant;
import java.util.UUID;

/** 운영진에게 보이는 신청한 사람. id는 회원이 아니라 신청이다. number는 순번이고, 추첨은 정하기 전이면 신청한 순서다 */
public record EventPersonResponse(UUID id, String name, String department, String admissionYear, Avatar avatar, String photoUrl, int number, EntryState state,
    Instant receivedAt) {

  public static EventPersonResponse from(PersonRow row) {
    return new EventPersonResponse(row.id(), row.name(), row.major(), AdmissionYear.of(row.studentId()), row.avatar(), row.photoUrl(),
        row.rank() == null ? row.number() : row.rank(), EntryState.of(row.status(), row.rank()), row.receivedAt());
  }
}
