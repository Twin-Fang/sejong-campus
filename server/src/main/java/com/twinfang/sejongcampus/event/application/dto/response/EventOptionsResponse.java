package com.twinfang.sejongcampus.event.application.dto.response;

import java.util.List;

/** 행사를 올릴 때 고를 것. hosts가 비어 있으면 올릴 수 없는 학생이다 */
public record EventOptionsResponse(List<EventHostResponse> hosts, List<EventMethodResponse> methods) {
}
