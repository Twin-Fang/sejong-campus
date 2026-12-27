package com.twinfang.sejongcampus.feed.application.dto.response;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 지웠거나 볼 수 없는 댓글은 답글이 있을 때만 나가고, 내용과 작성자가 null이다 */
public record FeedCommentResponse(UUID id, FeedMemberResponse author, boolean postAuthor, String content, boolean deleted, boolean mine,
    boolean liked, int likeCount, Instant createdAt, List<FeedCommentResponse> replies, UploaderResponse uploader) {

  public FeedCommentResponse withReplies(List<FeedCommentResponse> replies) {
    return new FeedCommentResponse(id, author, postAuthor, content, deleted, mine, liked, likeCount, createdAt, replies, uploader);
  }
}
