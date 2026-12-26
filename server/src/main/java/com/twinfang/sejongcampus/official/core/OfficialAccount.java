package com.twinfang.sejongcampus.official.core;

import com.twinfang.sejongcampus.event.core.EventHostType;
import java.time.Instant;
import java.util.UUID;

/** 공식 계정. open이 아니면 멈췄거나 지운 것이라 학생에게 보이지 않고 아무도 올릴 수 없다 */
public record OfficialAccount(UUID id, EventHostType type, OfficialKind kind, String name, String introduction, Instant stoppedAt, String stopReason,
    Instant deletedAt, Instant purgedAt, boolean open) {
}
