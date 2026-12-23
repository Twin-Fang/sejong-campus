package com.twinfang.sejongcampus.notice.application.dto.response;

import java.time.Instant;
import java.time.LocalDate;

public record NoticeStatsResponse(
    String source, long count, long embeddedCount, LocalDate oldestPublishedAt, LocalDate latestPublishedAt,
    Instant lastSavedAt) {
}
