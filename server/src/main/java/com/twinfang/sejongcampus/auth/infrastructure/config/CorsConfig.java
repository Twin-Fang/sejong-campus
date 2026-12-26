package com.twinfang.sejongcampus.auth.infrastructure.config;

import java.util.List;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpHeaders;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

@Configuration
public class CorsConfig {

  // 보안 체인마다 .cors(Customizer.withDefaults())로 이 빈을 함께 쓴다
  @Bean
  public CorsConfigurationSource corsConfigurationSource(@Value("${app.web.allowed-origins}") List<String> allowedOrigins) {
    CorsConfiguration configuration = new CorsConfiguration();
    configuration.setAllowedOrigins(allowedOrigins);
    configuration.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE"));
    configuration.setAllowedHeaders(List.of(HttpHeaders.CONTENT_TYPE));
    // 웹은 주소가 달라 열어 주지 않으면 다시 보낼 때를 읽지 못한다
    configuration.setExposedHeaders(List.of(HttpHeaders.RETRY_AFTER));
    configuration.setAllowCredentials(true);
    UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
    source.registerCorsConfiguration("/api/**", configuration);
    return source;
  }
}
