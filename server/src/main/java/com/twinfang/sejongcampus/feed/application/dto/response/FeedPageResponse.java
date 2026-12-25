package com.twinfang.sejongcampus.feed.application.dto.response;

import java.util.List;

/** nextCursor를 그대로 보내면 다음 글을 준다. 더 없으면 null이다 */
public record FeedPageResponse(List<FeedPostResponse> posts, String nextCursor) {
}
