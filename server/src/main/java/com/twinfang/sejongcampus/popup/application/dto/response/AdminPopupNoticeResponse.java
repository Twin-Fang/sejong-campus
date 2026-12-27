package com.twinfang.sejongcampus.popup.application.dto.response;

import java.time.Instant;
import java.util.UUID;

public record AdminPopupNoticeResponse(UUID id, String title, String body, String url, Instant startsAt, Instant endsAt,
    boolean enabled) {
}
