package com.twinfang.sejongcampus.study.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** sessionCount와 totalSeconds에는 지운 기록을 넣지 않는다 */
public record AdminStudyMemberResponse(UUID memberId, String studentId, String name, String major, boolean joined, boolean excluded,
    boolean running, long sessionCount, long totalSeconds, Instant lastStartedAt) {
}
