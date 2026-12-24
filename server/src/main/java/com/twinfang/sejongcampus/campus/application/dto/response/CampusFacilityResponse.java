package com.twinfang.sejongcampus.campus.application.dto.response;

// 응답 모양은 web/lib/api.ts의 Facility와 같다. building은 지도의 건물 이름과 같고, 전화번호가 없으면 phone은 null이다
public record CampusFacilityResponse(String name, String category, String building, String floor, String phone,
    double latitude, double longitude) {
}
