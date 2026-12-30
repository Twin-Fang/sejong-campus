package com.twinfang.sejongcampus.study.application.dto.response;

import com.twinfang.sejongcampus.study.core.StudyEndReason;
import java.time.Instant;
import java.util.UUID;

/** 도는 중이면 endReason이 null이다. 관리자가 지웠으면 removedAt이 있다 */
public record AdminStudySessionResponse(UUID id, Instant startedAt, Instant endedAt, long seconds, StudyEndReason endReason,
    Instant removedAt) {
}
