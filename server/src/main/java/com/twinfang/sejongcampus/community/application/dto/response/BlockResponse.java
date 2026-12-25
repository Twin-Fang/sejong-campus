package com.twinfang.sejongcampus.community.application.dto.response;

import java.time.Instant;
import java.util.UUID;

// 익명 글에서 차단했으면 author는 "20학번 컴퓨터공학과 익명"처럼 이름을 가린다
public record BlockResponse(UUID id, String author, Instant createdAt) {
}
