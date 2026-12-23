package com.twinfang.sejongcampus.community.application.dto.response;

import java.time.Instant;
import java.util.UUID;

// 탈퇴한 학생이면 name이 비어 있다
public record RestrictionResponse(UUID id, String studentId, String name, Instant restrictedUntil, String createdBy,
    Instant createdAt) {
}
