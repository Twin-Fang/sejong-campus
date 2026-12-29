package com.twinfang.sejongcampus.mcp.application.dto.response;

/** 허용하거나 거절한 뒤 브라우저가 옮겨 갈 AI 앱의 주소. 한 번만 쓸 수 있는 코드가 들어 있다 */
public record McpConsentResultResponse(String redirectUrl) {
}
