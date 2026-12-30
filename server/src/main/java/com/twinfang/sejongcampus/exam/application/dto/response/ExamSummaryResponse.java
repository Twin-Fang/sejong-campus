package com.twinfang.sejongcampus.exam.application.dto.response;

import com.twinfang.sejongcampus.exam.core.ExamKind;
import com.twinfang.sejongcampus.exam.core.ExamRefundStatus;
import java.time.Instant;
import java.util.UUID;

// refundStatus는 목록을 보는 학생이 낸 환불 요청의 상태다. 요청하지 않았거나 목록이 아니면 null이다
public record ExamSummaryResponse(UUID id, ExamKind kind, String courseName, String instructor, String termName, int likeCount,
    int dislikeCount, int salesCount, boolean onSale, boolean hidden, Instant createdAt, ExamRefundStatus refundStatus) {
}
