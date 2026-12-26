package com.twinfang.sejongcampus.event.application.dto.response;

import com.twinfang.sejongcampus.event.core.EventHostType;
import java.util.UUID;

/** 내가 행사를 올릴 수 있는 곳 */
public record EventHostResponse(EventHostType type, UUID id, String name) {
}
