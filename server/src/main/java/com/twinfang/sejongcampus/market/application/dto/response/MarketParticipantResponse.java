package com.twinfang.sejongcampus.market.application.dto.response;

import java.time.Instant;
import java.util.UUID;

// id는 회원 번호가 아니다. 이름을 가린 학생의 프로필을 찾을 수 없게 한다
public record MarketParticipantResponse(UUID id, String name, boolean selected, Instant joinedAt) {
}
