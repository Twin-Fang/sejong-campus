package com.twinfang.sejongcampus.community.application.dto.response;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import java.time.Instant;
import java.util.UUID;

public record PostDetailResponse(UUID id, UUID boardId, String boardName, String title, String content, String author,
    AuthorDisplay authorDisplay, boolean mine, boolean liked, int likeCount, int commentCount, Instant createdAt) {

}
