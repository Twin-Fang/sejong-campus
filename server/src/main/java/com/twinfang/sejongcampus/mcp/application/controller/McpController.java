package com.twinfang.sejongcampus.mcp.application.controller;

import com.twinfang.sejongcampus.mcp.application.dto.request.McpConsentRequest;
import com.twinfang.sejongcampus.mcp.application.dto.response.McpConnectionResponse;
import com.twinfang.sejongcampus.mcp.application.dto.response.McpConsentResponse;
import com.twinfang.sejongcampus.mcp.application.dto.response.McpConsentResultResponse;
import com.twinfang.sejongcampus.mcp.application.service.McpConnectionService;
import com.twinfang.sejongcampus.mcp.application.service.McpConsentService;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 외부 AI 앱을 허용하고, 연결한 것을 보고 끊는다. 도구는 QuizMcpTools에 있다 */
@RestController
@RequestMapping("/api/mcp")
@RequiredArgsConstructor
public class McpController {

  private final McpConsentService consentService;
  private final McpConnectionService connectionService;

  @GetMapping("/consents")
  public McpConsentResponse getConsent(@AuthenticationPrincipal Jwt jwt, @RequestParam String state) {
    return consentService.getConsent(memberId(jwt), state);
  }

  @PostMapping("/consents")
  public McpConsentResultResponse answer(JwtAuthenticationToken student, @Valid @RequestBody McpConsentRequest request) {
    return consentService.answer(student, request.state(), request.allowed());
  }

  @GetMapping("/connections")
  public List<McpConnectionResponse> getConnections(@AuthenticationPrincipal Jwt jwt) {
    return connectionService.getConnections(memberId(jwt));
  }

  @DeleteMapping("/connections/{id}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void disconnect(@AuthenticationPrincipal Jwt jwt, @PathVariable String id) {
    connectionService.disconnect(memberId(jwt), id);
  }

  private UUID memberId(Jwt jwt) {
    return UUID.fromString(jwt.getSubject());
  }
}
