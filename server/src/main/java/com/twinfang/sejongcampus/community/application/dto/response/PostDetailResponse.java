package com.twinfang.sejongcampus.community.application.dto.response;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

// authorProfileId는 이름을 공개하고 쓴 글의 작성자가 프로필도 공개했을 때만 있다
public record PostDetailResponse(UUID id, UUID boardId, String boardName, String title, String content, String author,
    AuthorDisplay authorDisplay, boolean mine, boolean liked, int likeCount, int commentCount, Instant createdAt,
    UUID authorProfileId, List<FileResponse> files, boolean scrapped, int scrapCount) {

  public PostDetailResponse withFiles(List<FileResponse> files) {
    return new PostDetailResponse(id, boardId, boardName, title, content, author, authorDisplay, mine, liked, likeCount, commentCount,
        createdAt, authorProfileId, files, scrapped, scrapCount);
  }
}
