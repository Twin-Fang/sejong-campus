package com.twinfang.sejongcampus.community.infrastructure.config;

import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
@RequiredArgsConstructor
public class CommunityConfig implements WebMvcConfigurer {

  private final CommunityConsentInterceptor communityConsentInterceptor;

  @Override
  public void addInterceptors(InterceptorRegistry registry) {
    registry.addInterceptor(communityConsentInterceptor)
        .addPathPatterns("/api/community/**", "/api/market/**", "/api/gatherings/**", "/api/lab-posts/**", "/api/chat/**", "/api/feed/**", "/api/stories/**",
            "/api/official-accounts/**", "/api/shop-reviews/**", "/api/shop-requests/**")
        .excludePathPatterns("/api/community/consent");
  }
}
