package com.twinfang.sejongcampus.common.infrastructure.config;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

@Component
@RequiredArgsConstructor
public class WorkerApiKeyInterceptor implements HandlerInterceptor {

  private static final String API_KEY_HEADER = "X-API-Key";

  private final WorkerApiProperties properties;

  @Override
  public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
    String apiKey = request.getHeader(API_KEY_HEADER);
    if (apiKey == null || !matches(apiKey)) {
      throw new CustomException(ErrorCode.UNAUTHORIZED);
    }
    return true;
  }

  // 응답 시간 차이로 키가 추측되지 않도록 상수 시간으로 비교한다
  private boolean matches(String apiKey) {
    return MessageDigest.isEqual(
        apiKey.getBytes(StandardCharsets.UTF_8),
        properties.apiKey().getBytes(StandardCharsets.UTF_8));
  }
}
