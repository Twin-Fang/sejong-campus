package com.twinfang.sejongcampus.auth.infrastructure.config;

import jakarta.servlet.DispatcherType;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.server.resource.web.BearerTokenResolver;
import org.springframework.security.oauth2.server.resource.web.DefaultBearerTokenResolver;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.servlet.util.matcher.PathPatternRequestMatcher;
import org.springframework.security.web.util.matcher.OrRequestMatcher;
import org.springframework.security.web.util.matcher.RequestMatcher;

@Configuration
@RequiredArgsConstructor
public class SecurityConfig {

  private static final PathPatternRequestMatcher.Builder PATHS = PathPatternRequestMatcher.withDefaults();
  // /api/internal/**은 워커 전용이며 자체 키로 보호한다
  private static final RequestMatcher PUBLIC_REQUESTS = new OrRequestMatcher(
      PATHS.matcher(HttpMethod.POST, "/api/auth/login"),
      PATHS.matcher(HttpMethod.GET, "/actuator/health"),
      PATHS.matcher(HttpMethod.GET, "/api/notices/**"),
      PATHS.matcher("/api/internal/**"));

  private final AuthErrorResponseWriter authErrorResponseWriter;

  @Bean
  public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
    return http
        .csrf(AbstractHttpConfigurer::disable)
        .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .authorizeHttpRequests(authorize -> authorize
            .dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()
            .requestMatchers(PUBLIC_REQUESTS).permitAll()
            .anyRequest().authenticated())
        .exceptionHandling(handling -> handling.authenticationEntryPoint(authErrorResponseWriter))
        .oauth2ResourceServer(resourceServer -> resourceServer
            .bearerTokenResolver(protectedOnlyBearerTokenResolver())
            .authenticationEntryPoint(authErrorResponseWriter)
            .jwt(Customizer.withDefaults()))
        .build();
  }

  // permitAll 경로라도 만료된 토큰이나 JWT가 아닌 키가 Authorization에 있으면 401이 되므로 해석하지 않는다
  private BearerTokenResolver protectedOnlyBearerTokenResolver() {
    DefaultBearerTokenResolver delegate = new DefaultBearerTokenResolver();
    return request -> PUBLIC_REQUESTS.matches(request) ? null : delegate.resolve(request);
  }
}
