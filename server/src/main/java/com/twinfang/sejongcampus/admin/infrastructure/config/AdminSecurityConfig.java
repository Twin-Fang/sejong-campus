package com.twinfang.sejongcampus.admin.infrastructure.config;

import com.twinfang.sejongcampus.admin.application.service.AdminSession;
import com.twinfang.sejongcampus.auth.infrastructure.config.AuthErrorResponseWriter;
import jakarta.servlet.http.Cookie;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.server.resource.web.BearerTokenResolver;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.servlet.util.matcher.PathPatternRequestMatcher;
import org.springframework.security.web.util.matcher.OrRequestMatcher;
import org.springframework.security.web.util.matcher.RequestMatcher;
import org.springframework.web.util.WebUtils;

@Configuration
public class AdminSecurityConfig {

  private static final PathPatternRequestMatcher.Builder PATHS = PathPatternRequestMatcher.withDefaults();
  private static final RequestMatcher PUBLIC_REQUESTS = new OrRequestMatcher(
      PATHS.matcher(HttpMethod.POST, "/api/admin/auth/login"),
      PATHS.matcher(HttpMethod.POST, "/api/admin/auth/logout"));

  // 학생용 필터 체인보다 먼저 /api/admin/**만 가져간다
  @Bean
  @Order(1)
  public SecurityFilterChain adminSecurityFilterChain(HttpSecurity http, AdminSession adminSession,
      AuthErrorResponseWriter authErrorResponseWriter) throws Exception {
    BearerTokenResolver cookieResolver = request -> {
      Cookie cookie = PUBLIC_REQUESTS.matches(request) ? null : WebUtils.getCookie(request, AdminSession.COOKIE_NAME);
      return cookie == null || cookie.getValue().isEmpty() ? null : cookie.getValue();
    };
    return http
        .securityMatcher("/api/admin/**")
        .cors(Customizer.withDefaults())
        .csrf(AbstractHttpConfigurer::disable)
        .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .authorizeHttpRequests(authorize -> authorize
            .requestMatchers(PUBLIC_REQUESTS).permitAll()
            .anyRequest().authenticated())
        .exceptionHandling(handling -> handling.authenticationEntryPoint(authErrorResponseWriter))
        .oauth2ResourceServer(resourceServer -> resourceServer
            .bearerTokenResolver(cookieResolver)
            .authenticationEntryPoint(authErrorResponseWriter)
            .jwt(jwt -> jwt.decoder(adminSession.decoder())))
        .build();
  }
}
