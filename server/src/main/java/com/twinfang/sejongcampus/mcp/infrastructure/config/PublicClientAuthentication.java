package com.twinfang.sejongcampus.mcp.infrastructure.config;

import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.security.authentication.AuthenticationProvider;
import org.springframework.security.core.Authentication;
import org.springframework.security.oauth2.core.ClientAuthenticationMethod;
import org.springframework.security.oauth2.core.OAuth2AuthenticationException;
import org.springframework.security.oauth2.core.OAuth2ErrorCodes;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2ClientAuthenticationToken;
import org.springframework.security.oauth2.server.authorization.client.RegisteredClient;
import org.springframework.security.oauth2.server.authorization.client.RegisteredClientRepository;
import org.springframework.security.web.authentication.AuthenticationConverter;

/**
 * 비밀번호가 없는 앱이 refresh 토큰을 바꾸거나 토큰을 취소하는 요청. 라이브러리는 PKCE로 코드를 바꿀 때만 비밀번호 없는 앱을 받는다.
 * 앱의 id는 비밀이 아니므로 토큰이 그 앱의 것인지는 라이브러리가 뒤에서 본다
 */
@RequiredArgsConstructor
public class PublicClientAuthentication implements AuthenticationConverter, AuthenticationProvider {

  private final RegisteredClientRepository clientRepository;

  /** PKCE를 확인하는 라이브러리의 토큰과 섞이지 않게 나눈다 */
  private static class Request extends OAuth2ClientAuthenticationToken {

    Request(String clientId) {
      super(clientId, ClientAuthenticationMethod.NONE, null, null);
    }
  }

  @Override
  public Authentication convert(HttpServletRequest request) {
    boolean refresh = "/oauth2/token".equals(request.getRequestURI()) && "refresh_token".equals(request.getParameter("grant_type"));
    boolean revoke = "/oauth2/revoke".equals(request.getRequestURI());
    String[] clientIds = request.getParameterValues("client_id");
    if (!refresh && !revoke || request.getHeader(HttpHeaders.AUTHORIZATION) != null || clientIds == null || clientIds.length != 1) {
      return null;
    }
    return new Request(clientIds[0]);
  }

  @Override
  public Authentication authenticate(Authentication authentication) {
    RegisteredClient client = clientRepository.findByClientId(authentication.getName());
    if (client == null) {
      throw new OAuth2AuthenticationException(OAuth2ErrorCodes.INVALID_CLIENT);
    }
    return new OAuth2ClientAuthenticationToken(client, ClientAuthenticationMethod.NONE, null);
  }

  @Override
  public boolean supports(Class<?> authentication) {
    return Request.class.isAssignableFrom(authentication);
  }
}
