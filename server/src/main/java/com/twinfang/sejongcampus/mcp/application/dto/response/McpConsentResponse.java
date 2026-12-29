package com.twinfang.sejongcampus.mcp.application.dto.response;

import java.util.List;

/** 허용 화면에 보일 것. clientName은 누구나 지어낼 수 있어 host를 꼭 함께 보인다. local이면 학생의 컴퓨터에서 도는 앱으로 돌아간다 */
public record McpConsentResponse(String clientName, String host, boolean local, List<String> permissions) {
}
