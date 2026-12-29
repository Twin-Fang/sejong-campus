package com.twinfang.sejongcampus.auth.infrastructure.config;

import com.twinfang.sejongcampus.auth.application.service.SessionCookie;
import com.twinfang.sejongcampus.member.application.service.PresenceRecorder;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import jakarta.servlet.http.Cookie;
import org.springframework.web.util.WebUtils;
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
import org.springframework.security.oauth2.server.resource.web.authentication.BearerTokenAuthenticationFilter;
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
      PATHS.matcher(HttpMethod.POST, "/api/auth/**"),
      PATHS.matcher(HttpMethod.GET, "/actuator/health"),
      PATHS.matcher(HttpMethod.GET, "/api/notices/**"),
      PATHS.matcher(HttpMethod.GET, "/api/campus/**"),
      PATHS.matcher(HttpMethod.GET, "/api/spaces/**"),
      PATHS.matcher(HttpMethod.GET, "/api/app/status"),
      PATHS.matcher(HttpMethod.GET, "/api/app/popup-notices"),
      PATHS.matcher("/api/banners/**"),
      PATHS.matcher(HttpMethod.GET, "/api/games"),
      PATHS.matcher(HttpMethod.GET, "/api/games/foods"),
      PATHS.matcher(HttpMethod.GET, "/api/games/cafeteria-menus"),
      PATHS.matcher(HttpMethod.GET, "/api/games/rooms/{id}/watch"),
      PATHS.matcher(HttpMethod.GET, "/api/games/rooms/{id}/pulse"),
      PATHS.matcher(HttpMethod.GET, "/api/quizzes/rooms/{id}/watch"),
      PATHS.matcher(HttpMethod.GET, "/api/quizzes/rooms/{id}/pulse"),
      PATHS.matcher(HttpMethod.GET, "/api/quizzes/rooms/{id}/questions/{number}/image"),
      PATHS.matcher(HttpMethod.GET, "/api/files/public/**"),
      PATHS.matcher("/api/exam-takedowns/**"),
      PATHS.matcher(HttpMethod.GET, "/api/showcases/**"),
      PATHS.matcher(HttpMethod.GET, "/api/clubs/**"),
      PATHS.matcher(HttpMethod.POST, "/api/showcases/ads/**"),
      PATHS.matcher("/api/internal/**"));

  private final AuthErrorResponseWriter authErrorResponseWriter;
  private final SuspensionRepository suspensionRepository;
  private final PresenceRecorder presenceRecorder;

  @Bean
  public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
    return http
        .cors(Customizer.withDefaults())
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
        .addFilterAfter(new SuspensionFilter(suspensionRepository, authErrorResponseWriter, presenceRecorder),
            BearerTokenAuthenticationFilter.class)
        .build();
  }

  // 공개 경로에서는 만료된 쿠키가 있어도 401이 되지 않게 해석하지 않는다
  private BearerTokenResolver protectedOnlyBearerTokenResolver() {
    return request -> {
      Cookie cookie = PUBLIC_REQUESTS.matches(request) ? null : WebUtils.getCookie(request, SessionCookie.NAME);
      return cookie == null || cookie.getValue().isEmpty() ? null : cookie.getValue();
    };
  }
}
