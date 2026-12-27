package com.twinfang.sejongcampus.feed.application.dto.response;

/** 단체의 이름으로 실제로 올린 학생. 같은 단체를 맡은 학생에게만 준다 */
public record UploaderResponse(String name, boolean me) {
}
