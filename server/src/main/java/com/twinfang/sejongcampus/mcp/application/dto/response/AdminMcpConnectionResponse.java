package com.twinfang.sejongcampus.mcp.application.dto.response;

import com.twinfang.sejongcampus.mcp.infrastructure.repository.McpConnectionRepository.McpConnection;

public record AdminMcpConnectionResponse(String studentId, String studentName, McpConnectionResponse connection) {

  public static AdminMcpConnectionResponse of(McpConnection connection) {
    return new AdminMcpConnectionResponse(connection.studentId(), connection.studentName(), McpConnectionResponse.of(connection));
  }
}
