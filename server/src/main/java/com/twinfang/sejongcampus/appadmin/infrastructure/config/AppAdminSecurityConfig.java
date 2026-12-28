package com.twinfang.sejongcampus.appadmin.infrastructure.config;

import com.twinfang.sejongcampus.appadmin.infrastructure.repository.AppAdminRepository;
import com.twinfang.sejongcampus.auth.application.service.SessionCookie;
import com.twinfang.sejongcampus.auth.infrastructure.config.AuthErrorResponseWriter;
import com.twinfang.sejongcampus.auth.infrastructure.config.SuspensionFilter;
import com.twinfang.sejongcampus.member.application.service.PresenceRecorder;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import jakarta.servlet.http.Cookie;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.server.resource.web.authentication.BearerTokenAuthenticationFilter;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.web.util.WebUtils;

/**
 * 등록한 학생이 앱에서 쓰는 관리 API. 웹 관리자 API(/api/admin/**)와 주소와 쿠키를 나눠 서로 열지 않는다.
 * 앱에 여는 기능은 이 주소의 컨트롤러에 하나씩 적은 것뿐이라, 웹에 새 API가 생겨도 앱에는 열리지 않는다
 */
@Configuration
public class AppAdminSecurityConfig {

  @Bean
  @Order(2)
  public SecurityFilterChain appAdminSecurityFilterChain(HttpSecurity http, AppAdminRepository appAdminRepository,
      SuspensionRepository suspensionRepository, PresenceRecorder presenceRecorder, AuthErrorResponseWriter authErrorResponseWriter) throws Exception {
    return http
        .securityMatcher("/api/app-admin/**")
        .cors(Customizer.withDefaults())
        .csrf(AbstractHttpConfigurer::disable)
        .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .authorizeHttpRequests(authorize -> authorize.anyRequest().authenticated())
        .exceptionHandling(handling -> handling.authenticationEntryPoint(authErrorResponseWriter))
        .oauth2ResourceServer(resourceServer -> resourceServer
            .bearerTokenResolver(request -> {
              Cookie cookie = WebUtils.getCookie(request, SessionCookie.NAME);
              return cookie == null || cookie.getValue().isEmpty() ? null : cookie.getValue();
            })
            .authenticationEntryPoint(authErrorResponseWriter)
            .jwt(Customizer.withDefaults()))
        // 탈퇴하거나 정지된 학생을 먼저 거절하고, 남은 학생이 등록됐는지 본다
        .addFilterAfter(new SuspensionFilter(suspensionRepository, authErrorResponseWriter, presenceRecorder),
            BearerTokenAuthenticationFilter.class)
        .addFilterAfter(new AppAdminFilter(appAdminRepository, authErrorResponseWriter), SuspensionFilter.class)
        .build();
  }
}
