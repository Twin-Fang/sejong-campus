package com.twinfang.sejongcampus.search.application.dto.response;

import java.util.UUID;

public record UnembeddedNoticeResponse(UUID id, String title, String content) {
}
