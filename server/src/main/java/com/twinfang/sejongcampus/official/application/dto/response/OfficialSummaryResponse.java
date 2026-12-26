package com.twinfang.sejongcampus.official.application.dto.response;

import com.twinfang.sejongcampus.event.core.EventHostType;
import java.util.UUID;

/** 내가 맡은 계정. open이 false면 멈췄거나 지워서 올릴 수 없고, 지운 것이면 deleted가 true다 */
public record OfficialSummaryResponse(UUID id, EventHostType type, String name, String logoUrl, String role, boolean open, boolean deleted) {
}
