package com.twinfang.sejongcampus.feed.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 신고, 차단, 좋아요의 대상. 이름은 관리자 기록과 주소에 쓰이므로 바꾸지 않는다 */
@Getter
@RequiredArgsConstructor
public enum FeedTarget {
  FEED_POST("feed_post", "post_id", "글"),
  FEED_COMMENT("feed_comment", "comment_id", "댓글"),
  STORY("story", "story_id", "스토리"),
  STORY_ANSWER("story_sticker_answer", "answer_id", "질문의 답");

  private final String table;
  private final String reportColumn;
  private final String label;
}
