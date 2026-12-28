package com.twinfang.sejongcampus.admin.application.dto.response;

import java.time.Instant;
import java.util.UUID;

public record AdminMemberSummaryResponse(UUID id, String studentId, String name, String major, String grade,
    String enrollmentStatus, Instant joinedAt, Instant lastQuestionAt, Instant lastSeenAt, boolean serviceSuspended,
    boolean communitySuspended, boolean examSuspended) {
}
