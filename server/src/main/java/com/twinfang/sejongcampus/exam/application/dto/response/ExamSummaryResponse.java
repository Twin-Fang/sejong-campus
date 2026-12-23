package com.twinfang.sejongcampus.exam.application.dto.response;

import com.twinfang.sejongcampus.exam.core.ExamKind;
import java.time.Instant;
import java.util.UUID;

public record ExamSummaryResponse(UUID id, ExamKind kind, String courseName, String instructor, String termName, int likeCount,
    int dislikeCount, int salesCount, boolean onSale, boolean hidden, Instant createdAt) {
}
