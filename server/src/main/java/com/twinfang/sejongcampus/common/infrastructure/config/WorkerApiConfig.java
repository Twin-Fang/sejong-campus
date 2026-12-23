package com.twinfang.sejongcampus.common.infrastructure.config;

import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
@RequiredArgsConstructor
public class WorkerApiConfig implements WebMvcConfigurer {

  private final WorkerApiKeyInterceptor workerApiKeyInterceptor;

  @Override
  public void addInterceptors(InterceptorRegistry registry) {
    registry.addInterceptor(workerApiKeyInterceptor).addPathPatterns("/api/internal/**");
  }
}
