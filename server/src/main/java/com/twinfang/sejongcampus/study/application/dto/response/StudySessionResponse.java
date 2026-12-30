package com.twinfang.sejongcampus.study.application.dto.response;

import com.twinfang.sejongcampus.study.core.StudyEndReason;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/** 도는 중이면 endedAt과 endReason이 null이다. date는 시작한 날이다 */
public record StudySessionResponse(UUID id, Instant startedAt, Instant endedAt, StudyEndReason endReason, long seconds,
    LocalDate date) {
}
