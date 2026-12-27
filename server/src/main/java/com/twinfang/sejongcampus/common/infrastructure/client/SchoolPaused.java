package com.twinfang.sejongcampus.common.infrastructure.client;

/** 학교가 막았거나 연속으로 답하지 않아 이 사이트로 보내는 요청을 잠시 멈췄다 */
public record SchoolPaused(String host) {
}
