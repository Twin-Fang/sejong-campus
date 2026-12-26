package com.twinfang.sejongcampus.event.application.dto.response;

/** 고를 수 있는 방식. immediate이면 신청하는 순간 정하고, 아니면 마감한 뒤 정한다 */
public record EventMethodResponse(String code, String label, boolean immediate) {
}
