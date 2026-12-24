package com.twinfang.sejongcampus.campus.application.dto.response;

/** from과 to는 YYYY-MM-DD이고, 하루짜리 일정은 둘이 같다 */
public record CampusScheduleResponse(String title, String from, String to) {
}
