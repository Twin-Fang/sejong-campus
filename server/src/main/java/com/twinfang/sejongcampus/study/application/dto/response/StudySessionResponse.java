package com.twinfang.sejongcampus.study.application.dto.response;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/** 도는 중이면 endedAt이 null이다. date는 시작한 날이다 */
public record StudySessionResponse(UUID id, Instant startedAt, Instant endedAt, long seconds, LocalDate date) {
}
