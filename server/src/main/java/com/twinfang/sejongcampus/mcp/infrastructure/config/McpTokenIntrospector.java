package com.twinfang.sejongcampus.mcp.infrastructure.config;

import com.twinfang.sejongcampus.mcp.infrastructure.repository.McpConnectionRepository;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.oauth2.core.DefaultOAuth2AuthenticatedPrincipal;
import org.springframework.security.oauth2.core.OAuth2AuthenticatedPrincipal;
import org.springframework.security.oauth2.server.authorization.OAuth2Authorization;
import org.springframework.security.oauth2.server.authorization.OAuth2AuthorizationService;
import org.springframework.security.oauth2.server.authorization.OAuth2TokenType;
import org.springframework.security.oauth2.server.resource.introspection.BadOpaqueTokenException;
import org.springframework.security.oauth2.server.resource.introspection.OpaqueTokenIntrospector;
import org.springframework.stereotype.Component;

/** 도구를 부를 때마다 DB에서 본다. 그래서 연결을 끊거나 탈퇴하거나 정지되면 바로 거절한다 */
@Component
@RequiredArgsConstructor
public class McpTokenIntrospector implements OpaqueTokenIntrospector {

  private final OAuth2AuthorizationService authorizationService;
  private final McpConnectionRepository connectionRepository;
  private final SuspensionRepository suspensionRepository;
  private final McpAddress address;

  @Override
  public OAuth2AuthenticatedPrincipal introspect(String token) {
    OAuth2Authorization authorization = authorizationService.findByToken(token, OAuth2TokenType.ACCESS_TOKEN);
    if (authorization == null || !authorization.getAccessToken().isActive()
        || !(authorization.getAccessToken().getClaims().get("aud") instanceof List<?> audience) || !audience.contains(address.resource())
        || !suspensionRepository.canUseService(UUID.fromString(authorization.getPrincipalName()))) {
      throw new BadOpaqueTokenException("쓸 수 없는 토큰");
    }
    connectionRepository.markUsed(authorization.getId());
    return new DefaultOAuth2AuthenticatedPrincipal(authorization.getPrincipalName(), Map.of("sub", authorization.getPrincipalName()),
        AuthorityUtils.createAuthorityList(authorization.getAccessToken().getToken().getScopes()));
  }
}
