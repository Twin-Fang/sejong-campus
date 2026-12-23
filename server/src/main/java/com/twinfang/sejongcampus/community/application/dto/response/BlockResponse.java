package com.twinfang.sejongcampus.community.application.dto.response;

import java.time.Instant;
import java.util.UUID;

// 익명 글에서 차단했으면 author는 "익명"이다
public record BlockResponse(UUID id, String author, Instant createdAt) {
}
