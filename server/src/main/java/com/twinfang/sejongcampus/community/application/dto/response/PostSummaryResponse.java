package com.twinfang.sejongcampus.community.application.dto.response;

import java.time.Instant;
import java.util.UUID;

// imageId는 붙인 파일 가운데 첫 사진이고, 사진이 없으면 null이다
public record PostSummaryResponse(UUID id, UUID boardId, String boardName, String title, String preview, String author,
    int likeCount, int commentCount, int fileCount, UUID imageId, Instant createdAt) {

}
