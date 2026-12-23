package com.twinfang.sejongcampus.graduate.application.dto.response;

import java.time.Instant;

public record GraduateSchoolCheckResponse(String name, String contentHash, Instant checkedAt) {
}
