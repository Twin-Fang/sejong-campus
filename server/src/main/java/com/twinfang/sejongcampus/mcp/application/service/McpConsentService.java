package com.twinfang.sejongcampus.mcp.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.mcp.application.dto.response.McpConsentResponse;
import com.twinfang.sejongcampus.mcp.application.dto.response.McpConsentResultResponse;
import com.twinfang.sejongcampus.mcp.core.McpRedirect;
import com.twinfang.sejongcampus.mcp.core.McpScope;
import com.twinfang.sejongcampus.mcp.infrastructure.config.McpAddress;
import com.twinfang.sejongcampus.mcp.infrastructure.repository.McpConnectionRepository;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.security.oauth2.core.OAuth2AuthenticationException;
import org.springframework.security.oauth2.core.endpoint.OAuth2AuthorizationRequest;
import org.springframework.security.oauth2.server.authorization.OAuth2Authorization;
import org.springframework.security.oauth2.server.authorization.OAuth2AuthorizationConsentService;
import org.springframework.security.oauth2.server.authorization.OAuth2AuthorizationService;
import org.springframework.security.oauth2.server.authorization.OAuth2TokenType;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationCodeRequestAuthenticationToken;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationConsentAuthenticationProvider;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationConsentAuthenticationToken;
import org.springframework.security.oauth2.server.authorization.client.RegisteredClient;
import org.springframework.security.oauth2.server.authorization.client.RegisteredClientRepository;
import org.springframework.security.oauth2.server.authorization.context.AuthorizationServerContext;
import org.springframework.security.oauth2.server.authorization.context.AuthorizationServerContextHolder;
import org.springframework.security.oauth2.server.authorization.settings.AuthorizationServerSettings;
import org.springframework.stereotype.Service;

/**
 * 허용 화면이 쓰는 일. state는 이 학생이 연 요청 하나만 가리키는 짐작할 수 없는 값이라, 남이 만든 요청을 허용하게 할 수 없다.
 * 라이브러리의 허용 주소는 폼을 받아 바로 다른 사이트로 옮기는데 웹의 CSP가 막으므로, 옮길 주소를 화면에 돌려준다
 */
@Service
@RequiredArgsConstructor
public class McpConsentService {

  private final RegisteredClientRepository clientRepository;
  private final OAuth2AuthorizationService authorizationService;
  private final OAuth2AuthorizationConsentService consentService;
  private final AuthorizationServerSettings settings;
  private final McpConnectionRepository connectionRepository;
  private final McpAddress address;

  public McpConsentResponse getConsent(UUID memberId, String state) {
    OAuth2Authorization authorization = requireMine(memberId, state);
    OAuth2AuthorizationRequest request = authorization.getAttribute(OAuth2AuthorizationRequest.class.getName());
    RegisteredClient client = clientRepository.findById(authorization.getRegisteredClientId());
    String host = McpRedirect.host(redirectUri(request, client));
    return new McpConsentResponse(client.getClientName(), host, McpRedirect.isLocal(host), McpScope.describe(request.getScopes()));
  }

  public McpConsentResultResponse answer(Authentication student, String state, boolean allowed) {
    OAuth2Authorization authorization = requireMine(UUID.fromString(student.getName()), state);
    OAuth2AuthorizationRequest request = authorization.getAttribute(OAuth2AuthorizationRequest.class.getName());
    RegisteredClient client = clientRepository.findById(authorization.getRegisteredClientId());
    Map<String, String> result;
    if (allowed) {
      connectionRepository.markAllowed(client.getId());
      result = Map.of("code", issueCode(student, state, client, request.getScopes()));
    } else {
      authorizationService.remove(authorization);
      result = Map.of("error", "access_denied");
    }
    return new McpConsentResultResponse(McpRedirect.withParameters(redirectUri(request, client), address.issuer(), request.getState(), result));
  }

  private String issueCode(Authentication student, String state, RegisteredClient client, Set<String> scopes) {
    // 라이브러리는 자기 주소로 들어온 요청에만 이 값을 채운다
    AuthorizationServerContextHolder.setContext(new AuthorizationServerContext() {
      @Override
      public String getIssuer() {
        return address.issuer();
      }

      @Override
      public AuthorizationServerSettings getAuthorizationServerSettings() {
        return settings;
      }
    });
    try {
      OAuth2AuthorizationCodeRequestAuthenticationToken result = (OAuth2AuthorizationCodeRequestAuthenticationToken)
          new OAuth2AuthorizationConsentAuthenticationProvider(clientRepository, authorizationService, consentService)
              .authenticate(new OAuth2AuthorizationConsentAuthenticationToken(address.issuer(), client.getClientId(), student, state, scopes, null));
      return result.getAuthorizationCode().getTokenValue();
    } catch (OAuth2AuthenticationException e) {
      // 허용하는 사이에 오래된 요청으로 지워졌거나 이미 답했다
      throw new CustomException(ErrorCode.MCP_CONSENT_EXPIRED);
    } finally {
      AuthorizationServerContextHolder.resetContext();
    }
  }

  private OAuth2Authorization requireMine(UUID memberId, String state) {
    OAuth2Authorization authorization = authorizationService.findByToken(state, new OAuth2TokenType("state"));
    if (authorization == null || !authorization.getPrincipalName().equals(memberId.toString())) {
      throw new CustomException(ErrorCode.MCP_CONSENT_EXPIRED);
    }
    return authorization;
  }

  // 돌아갈 주소를 적지 않은 요청은 하나만 등록한 앱일 때만 통과한다
  private String redirectUri(OAuth2AuthorizationRequest request, RegisteredClient client) {
    return request.getRedirectUri() == null ? client.getRedirectUris().iterator().next() : request.getRedirectUri();
  }
}
