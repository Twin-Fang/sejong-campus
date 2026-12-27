package com.twinfang.sejongcampus.feed.application.dto.response;

import java.time.Instant;

public record StoryViewerResponse(FeedMemberResponse member, Instant viewedAt, boolean liked) {
}
