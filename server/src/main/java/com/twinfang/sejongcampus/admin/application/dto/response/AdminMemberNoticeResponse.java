package com.twinfang.sejongcampus.admin.application.dto.response;

import java.time.Instant;
import java.util.UUID;

// at은 저장했거나 마지막으로 본 시각이다
public record AdminMemberNoticeResponse(UUID id, String title, String url, Instant at) {
}
