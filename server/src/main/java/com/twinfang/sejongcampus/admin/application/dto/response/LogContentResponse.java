package com.twinfang.sejongcampus.admin.application.dto.response;

// 파일이 크면 끝부분만 주고 truncated가 true다
public record LogContentResponse(String text, boolean truncated) {

}
