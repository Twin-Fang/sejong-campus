package com.twinfang.sejongcampus.mcp.application.controller;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.application.service.AdminAuthService;
import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.infrastructure.config.AdminAccess;
import com.twinfang.sejongcampus.mcp.application.dto.response.AdminMcpConnectionResponse;
import com.twinfang.sejongcampus.mcp.application.service.McpConnectionService;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/mcp")
@RequiredArgsConstructor
@AdminAccess(AdminPermission.MCP)
public class AdminMcpController {

  private final McpConnectionService connectionService;
  private final AdminAuthService adminAuthService;

  @GetMapping("/connections")
  public List<AdminMcpConnectionResponse> getConnections(@RequestParam(defaultValue = "") String keyword) {
    return connectionService.search(keyword);
  }

  @DeleteMapping("/connections/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void disconnect(@PathVariable String id, @AuthenticationPrincipal Jwt jwt) {
    connectionService.disconnectByAdmin(id, adminAuthService.displayName(jwt.getSubject()));
  }

  @GetMapping("/actions")
  public List<AdminActionResponse> getActions() {
    return connectionService.getActions();
  }
}
