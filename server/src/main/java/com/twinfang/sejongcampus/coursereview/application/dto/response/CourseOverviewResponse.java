package com.twinfang.sejongcampus.coursereview.application.dto.response;

// 개요가 없거나 학교에서 받지 못하면 overview가 null이다
public record CourseOverviewResponse(String overview) {
}
