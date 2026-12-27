package com.twinfang.sejongcampus.coursereview.application.dto.response;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.coursereview.core.Attendance;
import com.twinfang.sejongcampus.coursereview.core.ExamStyle;
import com.twinfang.sejongcampus.coursereview.core.Grading;
import com.twinfang.sejongcampus.coursereview.core.Teamwork;
import com.twinfang.sejongcampus.coursereview.core.Workload;
import java.time.Instant;
import java.util.UUID;

// 익명이라 쓴 사람은 넣지 않고, 내가 쓴 글인지만 알려 준다. teamwork, grading, attendance, term은 고르지 않았으면 null이다
public record CourseReviewResponse(UUID id, String courseNumber, String courseName, String instructor, int rating, Workload workload,
    ExamStyle exam, String content, int likeCount, boolean liked, boolean mine, boolean hidden, Instant createdAt,
    Teamwork teamwork, Grading grading, Attendance attendance, Term term) {
}
