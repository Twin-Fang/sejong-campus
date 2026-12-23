package com.twinfang.sejongcampus.community.application.dto.response;

import java.time.Instant;
import java.util.UUID;

public record PostSummaryResponse(UUID id, String boardName, String title, String preview, String author,
    int likeCount, int commentCount, Instant createdAt) {

}
