package com.twinfang.sejongcampus.feed.application.dto.response;

import java.time.Instant;
import java.util.UUID;

/** 스토리를 올린 학생이 보는 답 하나. value는 설문과 이모지 막대, content는 질문에만 있다 */
public record StickerAnswerResponse(UUID id, FeedMemberResponse member, Integer value, String content, Instant createdAt) {
}
