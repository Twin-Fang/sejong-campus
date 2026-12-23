package com.twinfang.sejongcampus.community.application.dto.response;

import java.time.Instant;
import java.util.UUID;

public record MyCommentResponse(UUID id, UUID postId, String postTitle, String content, Instant createdAt) {

}
