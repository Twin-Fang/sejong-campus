package com.twinfang.sejongcampus.member.application.dto.response;

import com.twinfang.sejongcampus.member.core.SuspensionScope;
import java.time.Instant;

// endsAt이 null이면 영구 정지다. active는 풀지 않았고 기간도 끝나지 않은 정지다
public record SuspensionResponse(long id, String studentId, SuspensionScope scope, String reason, String suspendedBy,
    Instant createdAt, Instant endsAt, Instant liftedAt, String liftedBy, boolean active) {
}
