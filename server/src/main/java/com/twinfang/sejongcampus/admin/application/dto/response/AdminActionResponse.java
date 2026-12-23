package com.twinfang.sejongcampus.admin.application.dto.response;

import com.twinfang.sejongcampus.admin.core.AdminActionType;
import java.time.Instant;

public record AdminActionResponse(long id, String adminName, AdminActionType type, String studentId, String detail,
    Instant createdAt) {
}
