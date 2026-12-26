package com.twinfang.sejongcampus.club.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** 세종캠퍼스가 회장단에게 보낸 안내. content는 하나를 열 때만 있고 목록에서는 null이다 */
public record ClubGuideResponse(UUID id, String title, String content, Instant createdAt, boolean read) {
}
