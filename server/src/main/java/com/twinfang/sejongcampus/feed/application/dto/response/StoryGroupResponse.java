package com.twinfang.sejongcampus.feed.application.dto.response;

import java.util.List;

/** 한 학생이나 단체의 스토리. stories는 오래된 것부터이고, friend면 답장할 수 있다 */
public record StoryGroupResponse(FeedMemberResponse author, boolean mine, boolean friend, boolean seen, List<StoryResponse> stories) {
}
