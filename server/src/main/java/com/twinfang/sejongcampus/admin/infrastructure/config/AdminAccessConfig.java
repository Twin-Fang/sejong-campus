package com.twinfang.sejongcampus.admin.infrastructure.config;

import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
@RequiredArgsConstructor
public class AdminAccessConfig implements WebMvcConfigurer {

  private final AdminAccessInterceptor adminAccessInterceptor;

  @Override
  public void addInterceptors(InterceptorRegistry registry) {
    registry.addInterceptor(adminAccessInterceptor)
        .addPathPatterns("/api/admin/**", "/api/app-admin/**")
        .excludePathPatterns("/api/admin/auth/login", "/api/admin/auth/logout");
  }
}
