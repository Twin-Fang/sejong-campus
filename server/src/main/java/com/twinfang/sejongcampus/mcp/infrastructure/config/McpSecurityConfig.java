package com.twinfang.sejongcampus.mcp.infrastructure.config;

import com.twinfang.sejongcampus.mcp.core.McpRedirect;
import com.twinfang.sejongcampus.mcp.core.McpScope;
import com.twinfang.sejongcampus.mcp.infrastructure.repository.McpRequestCountRepository;
import com.twinfang.sejongcampus.mcp.infrastructure.repository.TokenClaimCache;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.List;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.annotation.web.configurers.oauth2.server.authorization.OAuth2AuthorizationServerConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.oauth2.core.OAuth2AuthenticationException;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2ErrorCodes;
import org.springframework.security.oauth2.server.authorization.OAuth2AuthorizationServerMetadata;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationCodeAuthenticationProvider;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationCodeRequestAuthenticationException;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationCodeRequestAuthenticationProvider;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2AuthorizationCodeRequestAuthenticationToken;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2ClientRegistrationAuthenticationProvider;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2RefreshTokenAuthenticationProvider;
import org.springframework.security.oauth2.server.authorization.authentication.OAuth2TokenSingleUseRegistry;
import org.springframework.security.oauth2.server.authorization.client.RegisteredClientRepository;
import org.springframework.security.oauth2.server.resource.web.authentication.BearerTokenAuthenticationFilter;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.context.SecurityContextHolderFilter;
import org.springframework.web.util.UriComponentsBuilder;
import org.springframework.web.util.UriUtils;
import tools.jackson.databind.json.JsonMapper;

/**
 * 외부 AI 앱이 쓰는 두 곳. 학생이 허용하는 OAuth 주소는 지금의 로그인 쿠키로, 도구(/mcp)는 OAuth로 받은 토큰으로만 연다.
 * 나머지 /api/**는 Authorization 머리글을 읽지 않아 이 토큰으로 열리지 않는다
 */
@Configuration
@RequiredArgsConstructor
public class McpSecurityConfig {

  private static final String AUTHORIZE = "/oauth2/authorize";

  private final McpAddress address;
  private final McpRequestCountRepository countRepository;
  private final JsonMapper jsonMapper;

  @Bean
  @Order(3)
  public SecurityFilterChain mcpOAuthFilterChain(HttpSecurity http, RegisteredClientRepository clientRepository, TokenClaimCache claimCache,
      SessionCookieContextRepository sessionRepository) throws Exception {
    OAuth2AuthorizationServerConfigurer server = new OAuth2AuthorizationServerConfigurer();
    PublicClientAuthentication publicClient = new PublicClientAuthentication(clientRepository);
    OAuth2TokenSingleUseRegistry singleUseRegistry = new OAuth2TokenSingleUseRegistry(claimCache);
    return http
        .securityMatcher(server.getEndpointsMatcher())
        .with(server, it -> it
            .authorizationServerMetadataEndpoint(metadata -> metadata.authorizationServerMetadataCustomizer(this::describe))
            .clientRegistrationEndpoint(registration -> registration.openRegistrationAllowed(true).errorResponseHandler(this::sendRegistrationError).authenticationProviders(providers -> providers.forEach(provider -> {
              if (provider instanceof OAuth2ClientRegistrationAuthenticationProvider register) {
                register.setRegisteredClientConverter(McpOAuthConfig::register);
                // 받은 값은 등록하면서 우리가 정한 값으로 바꾼다. 라이브러리의 확인은 범위를 적은 앱을 모두 거절한다
                register.setAuthenticationValidator(context -> {
                });
              }
            })))
            .clientAuthentication(client -> client.authenticationConverter(publicClient).authenticationProvider(publicClient))
            .authorizationEndpoint(authorization -> authorization
                .consentPage(address.consentPage())
                .errorResponseHandler(this::sendError)
                .authenticationProviders(providers -> providers.forEach(provider -> {
                  if (provider instanceof OAuth2AuthorizationCodeRequestAuthenticationProvider request) {
                    request.setAuthenticationValidator(McpOAuthConfig.requestValidator(address));
                  }
                })))
            .tokenEndpoint(token -> token.authenticationProviders(providers -> providers.forEach(provider -> {
              if (provider instanceof OAuth2AuthorizationCodeAuthenticationProvider code) {
                code.setTokenSingleUseRegistry(singleUseRegistry);
              } else if (provider instanceof OAuth2RefreshTokenAuthenticationProvider refresh) {
                refresh.setTokenSingleUseRegistry(singleUseRegistry);
              }
            }))))
        .csrf(AbstractHttpConfigurer::disable)
        .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .authorizeHttpRequests(authorize -> authorize
            // 허용은 /api/mcp/consents로만 받는다
            .requestMatchers(HttpMethod.POST, AUTHORIZE).denyAll()
            .requestMatchers("/oauth2/introspect").denyAll()
            .requestMatchers(AUTHORIZE).authenticated()
            // 등록은 누구나 하고, 토큰 주소는 라이브러리가 앱을 확인한다
            .anyRequest().permitAll())
        .exceptionHandling(handling -> handling.authenticationEntryPoint(this::sendToLogin))
        .securityContext(context -> context.securityContextRepository(sessionRepository))
        .addFilterAfter(new McpRequestLimitFilter(countRepository), SecurityContextHolderFilter.class)
        .build();
  }

  @Bean
  @Order(4)
  public SecurityFilterChain mcpFilterChain(HttpSecurity http, McpTokenIntrospector introspector) throws Exception {
    return http
        .securityMatcher(McpAddress.ENDPOINT, McpAddress.RESOURCE_METADATA + "/**")
        .csrf(AbstractHttpConfigurer::disable)
        .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .authorizeHttpRequests(authorize -> authorize.anyRequest().authenticated())
        .exceptionHandling(handling -> handling.authenticationEntryPoint(this::askToConnect))
        .oauth2ResourceServer(resourceServer -> resourceServer
            .authenticationEntryPoint(this::askToConnect)
            .protectedResourceMetadata(metadata -> metadata.protectedResourceMetadataCustomizer(it -> it
                .resource(address.resource())
                .authorizationServer(address.issuer())
                .scopes(scopes -> scopes.addAll(McpScope.all()))
                .resourceName("세종캠퍼스")
                .tlsClientCertificateBoundAccessTokens(false)))
            .opaqueToken(opaque -> opaque.introspector(introspector)))
        .addFilterAfter(new McpRequestLimitFilter(countRepository), BearerTokenAuthenticationFilter.class)
        .build();
  }

  // 라이브러리는 우리가 받지 않는 방식까지 적는다. 앱은 여기 적힌 것을 골라 쓰므로 실제로 되는 것만 남긴다
  private void describe(OAuth2AuthorizationServerMetadata.Builder metadata) {
    metadata.claims(claims -> {
      claims.keySet().removeIf(it -> it.startsWith("introspection_") || it.startsWith("tls_") || it.startsWith("dpop_") || it.equals("jwks_uri"));
      claims.put("token_endpoint_auth_methods_supported", List.of("none"));
      claims.put("revocation_endpoint_auth_methods_supported", List.of("none"));
      claims.put("grant_types_supported", List.of("authorization_code", "refresh_token"));
      claims.put("scopes_supported", McpScope.all());
      claims.put("authorization_response_iss_parameter_supported", true);
    });
  }

  /** 전체 주소가 아니라 물음표 뒤만 넘긴다. 웹이 로그인한 뒤 돌아올 곳을 남이 바꿀 수 없다 */
  private void sendToLogin(HttpServletRequest request, HttpServletResponse response, AuthenticationException exception) throws IOException {
    if (!AUTHORIZE.equals(request.getRequestURI()) || !HttpMethod.GET.matches(request.getMethod())) {
      response.setStatus(HttpStatus.UNAUTHORIZED.value());
      return;
    }
    response.sendRedirect(UriComponentsBuilder.fromUriString(address.consentPage())
        .queryParam("request", UriUtils.encode(String.valueOf(request.getQueryString()), "UTF-8")).build(true).toUriString());
  }

  private void askToConnect(HttpServletRequest request, HttpServletResponse response, AuthenticationException exception) {
    response.setStatus(HttpStatus.UNAUTHORIZED.value());
    response.setHeader(HttpHeaders.WWW_AUTHENTICATE, "Bearer resource_metadata=\"" + address.resourceMetadata() + "\", scope=\"" + String.join(" ", McpScope.all()) + "\""
        + (request.getHeader(HttpHeaders.AUTHORIZATION) == null ? "" : ", error=\"invalid_token\""));
  }

  /** 라이브러리는 저장하다 난 오류의 글까지 그대로 보내서, 우리가 적은 설명만 알린다 */
  private void sendRegistrationError(HttpServletRequest request, HttpServletResponse response, AuthenticationException exception) throws IOException {
    OAuth2Error error = ((OAuth2AuthenticationException) exception).getError();
    Map<String, String> body = OAuth2ErrorCodes.INVALID_REDIRECT_URI.equals(error.getErrorCode()) && error.getDescription() != null
        ? Map.of("error", error.getErrorCode(), "error_description", error.getDescription()) : Map.of("error", error.getErrorCode());
    response.setStatus(HttpStatus.BAD_REQUEST.value());
    response.setContentType(MediaType.APPLICATION_JSON_VALUE);
    response.getOutputStream().write(jsonMapper.writeValueAsBytes(body));
  }

  /** 돌아갈 주소를 믿을 수 없으면 옮기지 않고 400으로 끝낸다 */
  private void sendError(HttpServletRequest request, HttpServletResponse response, AuthenticationException exception) throws IOException {
    OAuth2AuthorizationCodeRequestAuthenticationException error = (OAuth2AuthorizationCodeRequestAuthenticationException) exception;
    OAuth2AuthorizationCodeRequestAuthenticationToken authorization = error.getAuthorizationCodeRequestAuthentication();
    if (authorization == null || authorization.getRedirectUri() == null) {
      response.sendError(HttpStatus.BAD_REQUEST.value());
      return;
    }
    response.sendRedirect(McpRedirect.withParameters(authorization.getRedirectUri(), address.issuer(), authorization.getState(),
        Map.of("error", error.getError().getErrorCode())));
  }
}
