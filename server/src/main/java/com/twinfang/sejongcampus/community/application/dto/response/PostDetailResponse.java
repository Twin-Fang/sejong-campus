package com.twinfang.sejongcampus.community.application.dto.response;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record PostDetailResponse(UUID id, UUID boardId, String boardName, String title, String content, String author,
    AuthorDisplay authorDisplay, boolean mine, boolean liked, int likeCount, int commentCount, Instant createdAt, List<FileResponse> files) {

  public PostDetailResponse withFiles(List<FileResponse> files) {
    return new PostDetailResponse(id, boardId, boardName, title, content, author, authorDisplay, mine, liked, likeCount, commentCount,
        createdAt, files);
  }
}
