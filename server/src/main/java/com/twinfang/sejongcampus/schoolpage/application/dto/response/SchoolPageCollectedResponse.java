package com.twinfang.sejongcampus.schoolpage.application.dto.response;

import java.time.Instant;

public record SchoolPageCollectedResponse(String url, Instant collectedAt) {
}
