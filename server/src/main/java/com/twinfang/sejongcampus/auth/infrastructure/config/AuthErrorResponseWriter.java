package com.twinfang.sejongcampus.auth.infrastructure.config;

import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.common.application.exception.ErrorResponse;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.stereotype.Component;
import tools.jackson.databind.json.JsonMapper;

// 필터 단계 예외는 GlobalExceptionHandler가 받지 못하므로 같은 ErrorResponse 모양으로 직접 쓴다
@Component
@RequiredArgsConstructor
public class AuthErrorResponseWriter implements AuthenticationEntryPoint {

  private final JsonMapper jsonMapper;

  @Override
  public void commence(HttpServletRequest request, HttpServletResponse response,
      AuthenticationException authException) throws IOException {
    write(response, ErrorCode.UNAUTHORIZED);
  }

  public void write(HttpServletResponse response, ErrorCode errorCode) throws IOException {
    response.setStatus(errorCode.getHttpStatus().value());
    response.setContentType("application/json;charset=UTF-8");
    response.getOutputStream().write(jsonMapper.writeValueAsBytes(ErrorResponse.of(errorCode)));
  }
}
