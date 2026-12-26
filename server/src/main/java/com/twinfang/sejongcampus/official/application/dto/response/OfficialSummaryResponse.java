package com.twinfang.sejongcampus.official.application.dto.response;

import com.twinfang.sejongcampus.event.core.EventHostType;
import java.util.UUID;

/** 내가 맡은 계정. open이 false면 멈췄거나 지워서 올릴 수 없다 */
public record OfficialSummaryResponse(UUID id, EventHostType type, String name, String logoUrl, String role, boolean open) {
}
