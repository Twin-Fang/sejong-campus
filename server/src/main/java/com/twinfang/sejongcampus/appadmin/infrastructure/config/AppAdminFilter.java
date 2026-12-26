package com.twinfang.sejongcampus.appadmin.infrastructure.config;

import com.twinfang.sejongcampus.appadmin.infrastructure.repository.AppAdminRepository;
import com.twinfang.sejongcampus.auth.infrastructure.config.AuthErrorResponseWriter;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.filter.OncePerRequestFilter;

// 웹에서 빼면 바로 다음 요청부터 막히도록 토큰에 적지 않고 요청마다 등록했는지 본다
@RequiredArgsConstructor
public class AppAdminFilter extends OncePerRequestFilter {

  /** 관리 기록과 처리한 사람에 남길 이름이 담긴 요청의 속성 */
  public static final String ADMIN_NAME = "appAdminName";

  private final AppAdminRepository appAdminRepository;
  private final AuthErrorResponseWriter authErrorResponseWriter;

  @Override
  protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
      throws ServletException, IOException {
    // 로그인하지 않은 요청은 뒤의 인가에서 401로 거절된다
    if (SecurityContextHolder.getContext().getAuthentication() instanceof JwtAuthenticationToken token) {
      Optional<String> name = appAdminRepository.findName(UUID.fromString(token.getName()));
      if (name.isEmpty()) {
        authErrorResponseWriter.write(response, ErrorCode.APP_ADMIN_ONLY);
        return;
      }
      // 웹에서 한 일과 구별한다
      request.setAttribute(ADMIN_NAME, name.get() + "(앱)");
    }
    chain.doFilter(request, response);
  }
}
