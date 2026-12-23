package com.twinfang.sejongcampus.community.application.dto.response;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

// authorProfileId는 이름을 공개하고 쓴 댓글의 작성자가 프로필도 공개했을 때만 있다.
// 지웠거나 볼 수 없는 댓글은 답글이 있을 때만 나가고, 내용과 작성자가 비어 있다
public record CommentResponse(UUID id, String author, boolean postAuthor, String content, boolean deleted, boolean mine,
    boolean liked, int likeCount, Instant createdAt, UUID authorProfileId, List<CommentResponse> replies) {

  public CommentResponse withReplies(List<CommentResponse> replies) {
    return new CommentResponse(id, author, postAuthor, content, deleted, mine, liked, likeCount, createdAt,
        authorProfileId, replies);
  }
}
