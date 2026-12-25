package com.twinfang.sejongcampus.feed.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 신고, 차단, 좋아요의 대상. 이름은 관리자 기록과 주소에 쓰이므로 바꾸지 않는다 */
@Getter
@RequiredArgsConstructor
public enum FeedTarget {
  FEED_POST("feed_post", "post_id"),
  FEED_COMMENT("feed_comment", "comment_id"),
  STORY("story", "story_id");

  private final String table;
  private final String reportColumn;
}
