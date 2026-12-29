package com.twinfang.sejongcampus.mcp.infrastructure.config;

import com.twinfang.sejongcampus.mcp.core.McpRedirect;
import com.twinfang.sejongcampus.mcp.core.McpScope;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import io.modelcontextprotocol.server.transport.DefaultServerTransportSecurityValidator;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.Collection;
import java.util.Collections;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.function.Consumer;
import org.springframework.ai.mcp.customizer.McpServerCustomizer;
import org.springframework.ai.mcp.server.webmvc.transport.WebMvcStatelessServerTransport;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.jdbc.core.JdbcOperations;
import org.springframework.security.crypto.keygen.Base64StringKeyGenerator;
import org.springframework.security.oauth2.core.AuthorizationGrantType;
import org.springframework.security.oauth2.core.ClientAuthenticationMethod;
import org.springframework.security.oauth2.core.OAuth2AuthenticationException;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2ErrorCodes;
import org.springframework.security.oauth2.core.OAuth2RefreshToken;
import org.springframework.security.oauth2.core.OAuth2Token;
import org.springframework.security.oauth2.server.authorization.OAuth2AuthorizationConsent;
import org.springframework.security.oauth2.server.authorization.OAuth2AuthorizationConsentService;
import org.springframework.security.oauth2.server.authorization.OAuth2ClientRegistration;
import org.springframework.security.oauth2.server.authorization.OAuth2TokenType;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationCodeRequestAuthenticationContext;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationCodeRequestAuthenticationException;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationCodeRequestAuthenticationToken;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationCodeRequestAuthenticationValidator;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationGrantAuthenticationToken;
import org.springframework.security.oauth2.server.authorization.client.JdbcRegisteredClientRepository;
import org.springframework.security.oauth2.server.authorization.client.RegisteredClient;
import org.springframework.security.oauth2.server.authorization.client.RegisteredClientRepository;
import org.springframework.security.oauth2.server.authorization.converter.OAuth2ClientRegistrationRegisteredClientConverter;
import org.springframework.security.oauth2.server.authorization.settings.AuthorizationServerSettings;
import org.springframework.security.oauth2.server.authorization.settings.ClientSettings;
import org.springframework.security.oauth2.server.authorization.settings.OAuth2TokenFormat;
import org.springframework.security.oauth2.server.authorization.token.DelegatingOAuth2TokenGenerator;
import org.springframework.security.oauth2.server.authorization.token.OAuth2AccessTokenGenerator;
import org.springframework.security.oauth2.server.authorization.token.OAuth2TokenGenerator;

/** 외부 AI 앱을 등록하고 토큰을 내주는 규칙. 절차는 Spring Security Authorization Server가 하고, 여기는 라이브러리의 기본값과 다른 것만 정한다 */
@Configuration
public class McpOAuthConfig {

  private static final Duration ACCESS_TOKEN_TTL = Duration.ofHours(1);
  private static final Duration REFRESH_TOKEN_TTL = Duration.ofDays(30);
  private static final int MAX_NAME_LENGTH = 60;
  private static final int MAX_REDIRECTS = 10;
  private static final int MAX_MCP_REQUEST_BYTES = 1024 * 1024;

  @Bean
  public AuthorizationServerSettings authorizationServerSettings(McpAddress address) {
    return AuthorizationServerSettings.builder().issuer(address.issuer()).build();
  }

  @Bean
  public RegisteredClientRepository registeredClientRepository(JdbcOperations jdbcOperations) {
    return new JdbcRegisteredClientRepository(jdbcOperations);
  }

  /** 허용한 것을 기억하지 않고 연결할 때마다 묻는다. 비밀번호가 없는 앱은 다른 앱이 흉내 낼 수 있어 묻지 않고 넘기면 안 된다 */
  @Bean
  public OAuth2AuthorizationConsentService authorizationConsentService() {
    return new OAuth2AuthorizationConsentService() {
      @Override
      public void save(OAuth2AuthorizationConsent consent) {
      }

      @Override
      public void remove(OAuth2AuthorizationConsent consent) {
      }

      @Override
      public OAuth2AuthorizationConsent findById(String registeredClientId, String principalName) {
        return null;
      }
    };
  }

  /** 서명 키가 필요 없는 불투명 토큰을 쓴다. 라이브러리는 비밀번호 없는 앱에 refresh 토큰을 주지 않아서 그 부분만 직접 만든다 */
  @Bean
  public OAuth2TokenGenerator<OAuth2Token> mcpTokenGenerator(McpAddress address, SuspensionRepository suspensionRepository) {
    OAuth2AccessTokenGenerator accessTokenGenerator = new OAuth2AccessTokenGenerator();
    accessTokenGenerator.setAccessTokenCustomizer(context -> {
      OAuth2AuthorizationGrantAuthenticationToken grant = context.getAuthorizationGrant();
      if (!isOurResource(grant.getAdditionalParameters().get("resource"), address)) {
        throw new OAuth2AuthenticationException("invalid_target");
      }
      if (!suspensionRepository.canUseService(UUID.fromString(context.getPrincipal().getName()))) {
        throw new OAuth2AuthenticationException(OAuth2ErrorCodes.INVALID_GRANT);
      }
      // DB에서 다시 읽을 때 라이브러리가 허락한 목록의 종류만 풀 수 있다. List.of는 풀리지 않는다
      context.getClaims().audience(Collections.singletonList(address.resource()));
    });
    Base64StringKeyGenerator refreshTokenKeys = new Base64StringKeyGenerator(Base64.getUrlEncoder().withoutPadding(), 96);
    OAuth2TokenGenerator<OAuth2RefreshToken> refreshTokenGenerator = context -> {
      if (!OAuth2TokenType.REFRESH_TOKEN.equals(context.getTokenType())) {
        return null;
      }
      Instant now = Instant.now();
      return new OAuth2RefreshToken(refreshTokenKeys.generateKey(), now, now.plus(REFRESH_TOKEN_TTL));
    };
    return new DelegatingOAuth2TokenGenerator(accessTokenGenerator, refreshTokenGenerator);
  }

  /** Origin이 있으면 브라우저가 보낸 것이다. 토큰을 쿠키로 받지 않지만 모르는 사이트의 요청은 읽기 전에 거절한다 */
  @Bean
  public McpServerCustomizer<WebMvcStatelessServerTransport.Builder> mcpTransportCustomizer() {
    return builder -> builder.maxRequestSize(MAX_MCP_REQUEST_BYTES)
        .securityValidator(DefaultServerTransportSecurityValidator.builder().allowedOrigins(List.of("https://claude.ai", "https://chatgpt.com")).build());
  }

  /** 누구나 등록할 수 있다. 앱이 보낸 값 가운데 이름과 돌아갈 주소만 쓰고 나머지는 우리가 정한 값으로 바꿔 돌려준다(RFC 7591 3.2.1) */
  static RegisteredClient register(OAuth2ClientRegistration request) {
    List<String> redirectUris = request.getRedirectUris();
    if (redirectUris == null || redirectUris.isEmpty() || redirectUris.size() > MAX_REDIRECTS || !redirectUris.stream().allMatch(McpRedirect::isAllowed)) {
      throw new OAuth2AuthenticationException(new OAuth2Error(OAuth2ErrorCodes.INVALID_REDIRECT_URI,
          "redirect_uris must be 1 to 10 https or http loopback (localhost, 127.0.0.1) URLs", null));
    }
    OAuth2ClientRegistrationRegisteredClientConverter converter = new OAuth2ClientRegistrationRegisteredClientConverter();
    converter.setTokenSettingsCustomizer(settings -> settings.accessTokenFormat(OAuth2TokenFormat.REFERENCE)
        .accessTokenTimeToLive(ACCESS_TOKEN_TTL).refreshTokenTimeToLive(REFRESH_TOKEN_TTL).reuseRefreshTokens(false));
    return RegisteredClient.from(converter.convert(request))
        .clientName(toName(request.getClientName(), redirectUris.getFirst()))
        .clientSecret(null)
        .clientAuthenticationMethods(it -> replace(it, List.of(ClientAuthenticationMethod.NONE)))
        .authorizationGrantTypes(it -> replace(it, List.of(AuthorizationGrantType.AUTHORIZATION_CODE, AuthorizationGrantType.REFRESH_TOKEN)))
        .scopes(it -> replace(it, McpScope.all()))
        .clientSettings(ClientSettings.builder().requireProofKey(true).requireAuthorizationConsent(true).build())
        .build();
  }

  /** 범위는 등록할 때의 값이 아니라 지금 있는 것과 견준다. 그래야 새 기능의 도구를 더해도 앱이 다시 등록하지 않는다 */
  static Consumer<OAuth2AuthorizationCodeRequestAuthenticationContext> requestValidator(McpAddress address) {
    return context -> {
      OAuth2AuthorizationCodeRequestAuthenticationToken request = context.getAuthentication();
      String redirectUri = request.getRedirectUri();
      if (redirectUri == null || context.getRegisteredClient().getRedirectUris().stream().noneMatch(it -> McpRedirect.isSameLocalhost(it, redirectUri))) {
        OAuth2AuthorizationCodeRequestAuthenticationValidator.DEFAULT_REDIRECT_URI_VALIDATOR.accept(context);
      }
      if (request.getScopes().isEmpty() || !McpScope.all().containsAll(request.getScopes())) {
        throw new OAuth2AuthorizationCodeRequestAuthenticationException(new OAuth2Error(OAuth2ErrorCodes.INVALID_SCOPE), request);
      }
      if (!isOurResource(request.getAdditionalParameters().get("resource"), address)) {
        throw new OAuth2AuthorizationCodeRequestAuthenticationException(new OAuth2Error("invalid_target"), request);
      }
    };
  }

  // 적지 않으면 우리가 가진 하나로 본다(RFC 8707). 여러 개를 적으면 배열로 온다
  private static boolean isOurResource(Object resource, McpAddress address) {
    return resource == null || address.resource().equals(resource);
  }

  // 화면의 글을 흉내 내지 못하게 줄바꿈과 보이지 않는 글자, 글의 방향을 바꾸는 글자를 뺀다
  private static String toName(String name, String redirectUri) {
    String cleaned = name == null ? "" : name.replaceAll("\\p{C}|\\p{Zl}|\\p{Zp}", "").strip();
    return cleaned.isEmpty() ? McpRedirect.host(redirectUri) : cleaned.codePoints().limit(MAX_NAME_LENGTH)
        .collect(StringBuilder::new, StringBuilder::appendCodePoint, StringBuilder::append).toString();
  }

  private static <T> void replace(Set<T> values, Collection<T> replacements) {
    values.clear();
    values.addAll(replacements);
  }
}
