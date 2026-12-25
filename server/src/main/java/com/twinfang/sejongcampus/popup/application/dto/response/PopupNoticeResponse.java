package com.twinfang.sejongcampus.popup.application.dto.response;

import java.util.UUID;

public record PopupNoticeResponse(UUID id, String title, String body, String url) {
}
