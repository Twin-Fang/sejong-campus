package com.twinfang.sejongcampus.coursereview.application.dto.response;

import java.math.BigDecimal;

public record CourseSummaryResponse(String courseNumber, String courseName, String instructor, BigDecimal averageRating, int reviewCount) {
}
