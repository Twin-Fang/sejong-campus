package com.twinfang.sejongcampus.feed.application.dto.response;

import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Author;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Report;
import com.twinfang.sejongcampus.feed.core.FeedAudience;
import com.twinfang.sejongcampus.feed.core.FeedTarget;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 신고된 피드 글, 댓글, 스토리, 질문의 답 하나. 댓글이면 postContent가 그 글의 내용이고, 질문의 답이면 그 질문이다. stickers는 스토리에만 있다. 단체의 이름으로 올렸으면 account가 있고 author는 실제로 올린 학생이다. 탈퇴했으면 null이다 */
public record ReportedFeedResponse(FeedTarget target, UUID id, String postContent, String content, FeedAudience audience, boolean hidden, Instant createdAt,
    Account account, Author author, List<Report> reports, Instant handledAt, String handledBy, List<FileResponse> files, Instant deletedAt, List<AdminStickerResponse> stickers) {

  public record Account(UUID id, String name) {
  }

  public ReportedFeedResponse withReports(List<Report> reports) {
    return new ReportedFeedResponse(target, id, postContent, content, audience, hidden, createdAt, account, author, reports, handledAt, handledBy, files, deletedAt, stickers);
  }

  public ReportedFeedResponse withFiles(List<FileResponse> files) {
    return new ReportedFeedResponse(target, id, postContent, content, audience, hidden, createdAt, account, author, reports, handledAt, handledBy, files, deletedAt, stickers);
  }

  public ReportedFeedResponse withStickers(List<AdminStickerResponse> stickers) {
    return new ReportedFeedResponse(target, id, postContent, content, audience, hidden, createdAt, account, author, reports, handledAt, handledBy, files, deletedAt, stickers);
  }
}
