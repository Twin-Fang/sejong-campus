package com.twinfang.sejongcampus.game.application.dto.response;

/** 화면이 짧은 간격으로 묻는 값. version이 달라졌거나 닫혔으면 방을 다시 받는다 */
public record GamePulseResponse(long version, boolean closed, int watcherCount) {
}
