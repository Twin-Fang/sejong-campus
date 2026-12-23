package com.twinfang.sejongcampus.coursereview.application.dto.response;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record ReportedReviewResponse(UUID id, String courseName, String instructor, int rating, String content, List<String> reasons,
    Instant createdAt, Instant hiddenAt, String hiddenBy) {
}
