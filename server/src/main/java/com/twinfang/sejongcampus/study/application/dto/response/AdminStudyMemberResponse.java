package com.twinfang.sejongcampus.study.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** sessionCount와 totalSeconds에는 지운 기록을 넣지 않는다. 순위에서 뺀 학생이 아니면 excludedAt과 excludedReason은 null이다 */
public record AdminStudyMemberResponse(UUID memberId, String studentId, String name, String major, boolean joined, boolean excluded,
    Instant excludedAt, String excludedReason, boolean running, long sessionCount, long totalSeconds, Instant lastStartedAt) {
}
