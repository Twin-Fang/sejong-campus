package com.twinfang.sejongcampus.coursereview.application.dto.response;

import com.twinfang.sejongcampus.coursereview.core.ExamStyle;
import com.twinfang.sejongcampus.coursereview.core.Workload;
import java.time.Instant;
import java.util.UUID;

// 익명이라 쓴 사람은 넣지 않고, 내가 쓴 글인지만 알려 준다
public record CourseReviewResponse(UUID id, String courseNumber, String courseName, String instructor, int rating, Workload workload,
    ExamStyle exam, String content, int likeCount, boolean liked, boolean mine, boolean hidden, Instant createdAt) {
}
