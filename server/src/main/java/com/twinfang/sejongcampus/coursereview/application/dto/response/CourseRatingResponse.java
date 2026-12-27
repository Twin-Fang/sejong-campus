package com.twinfang.sejongcampus.coursereview.application.dto.response;

import com.twinfang.sejongcampus.coursereview.core.Attendance;
import com.twinfang.sejongcampus.coursereview.core.ExamStyle;
import com.twinfang.sejongcampus.coursereview.core.Grading;
import com.twinfang.sejongcampus.coursereview.core.Teamwork;
import com.twinfang.sejongcampus.coursereview.core.Workload;
import java.math.BigDecimal;
import java.util.Map;

// 항목마다 고른 사람 수. 아무도 고르지 않은 값은 0이다. 강의평이 없으면 averageRating이 null이다
public record CourseRatingResponse(BigDecimal averageRating, int reviewCount, Map<Integer, Integer> ratings, Map<Workload, Integer> workload,
    Map<ExamStyle, Integer> exam, Map<Teamwork, Integer> teamwork, Map<Grading, Integer> grading, Map<Attendance, Integer> attendance) {
}
