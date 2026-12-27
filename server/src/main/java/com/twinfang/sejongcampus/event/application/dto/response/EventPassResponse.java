package com.twinfang.sejongcampus.event.application.dto.response;

/** missed는 늦어서 뺀 사람, promoted는 새로 당첨된 사람이다 */
public record EventPassResponse(int missed, int promoted) {
}
