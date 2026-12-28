package com.twinfang.sejongcampus.admin.application.dto.response;

/** 가입한 회원 수. today와 recent는 오늘과 최근 7일에 가입한 회원, suspended는 지금 유효한 정지가 있는 회원이다 */
public record AdminMemberCountsResponse(long total, long today, long recent, long suspended) {
}
