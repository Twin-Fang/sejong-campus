package com.twinfang.sejongcampus.mcp.application.dto.response;

import com.twinfang.sejongcampus.mcp.core.McpRedirect;
import com.twinfang.sejongcampus.mcp.core.McpScope;
import com.twinfang.sejongcampus.mcp.infrastructure.repository.McpConnectionRepository.McpConnection;
import java.time.Instant;
import java.util.List;

/** 내가 연결한 AI 하나. clientName은 앱이 스스로 적은 이름이라 host와 함께 보인다. permissions는 허용한 일이다. 쓴 적이 없으면 lastUsedAt이 null이다 */
public record McpConnectionResponse(String id, String clientName, String host, List<String> permissions, Instant createdAt, Instant lastUsedAt) {

  public static McpConnectionResponse of(McpConnection connection) {
    return new McpConnectionResponse(connection.id(), connection.clientName(), McpRedirect.host(connection.redirectUri()),
        McpScope.describe(List.of(connection.scopes().split(","))), connection.createdAt(), connection.lastUsedAt());
  }
}
