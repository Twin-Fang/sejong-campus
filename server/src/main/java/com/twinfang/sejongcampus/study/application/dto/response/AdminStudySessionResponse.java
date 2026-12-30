package com.twinfang.sejongcampus.study.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** 관리자가 지웠으면 removedAt이 있다 */
public record AdminStudySessionResponse(UUID id, Instant startedAt, Instant endedAt, long seconds, Instant removedAt) {
}
