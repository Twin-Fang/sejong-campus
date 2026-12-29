package com.twinfang.sejongcampus.mcp.infrastructure.config;

import com.twinfang.sejongcampus.auth.application.service.SessionCookie;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContext;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.web.context.HttpRequestResponseHolder;
import org.springframework.security.web.context.SecurityContextRepository;
import org.springframework.stereotype.Component;
import org.springframework.web.util.WebUtils;

/**
 * 지금의 로그인 쿠키로 누구인지 안다. 라이브러리가 허용 요청을 토큰 필터보다 먼저 읽어서, 다른 보안 설정처럼 토큰 필터로 쿠키를 풀면 늦다.
 * 정지됐거나 탈퇴한 학생은 로그인하지 않은 것으로 본다
 */
@Component
@RequiredArgsConstructor
public class SessionCookieContextRepository implements SecurityContextRepository {

  private final JwtDecoder jwtDecoder;
  private final SuspensionRepository suspensionRepository;

  @Override
  public SecurityContext loadContext(HttpRequestResponseHolder holder) {
    SecurityContext context = SecurityContextHolder.createEmptyContext();
    findMember(holder.getRequest())
        .ifPresent(it -> context.setAuthentication(UsernamePasswordAuthenticationToken.authenticated(it, null, List.of())));
    return context;
  }

  @Override
  public void saveContext(SecurityContext context, HttpServletRequest request, HttpServletResponse response) {
  }

  @Override
  public boolean containsContext(HttpServletRequest request) {
    return findMember(request).isPresent();
  }

  private Optional<String> findMember(HttpServletRequest request) {
    Cookie cookie = WebUtils.getCookie(request, SessionCookie.NAME);
    if (cookie == null || cookie.getValue().isEmpty()) {
      return Optional.empty();
    }
    try {
      return Optional.of(jwtDecoder.decode(cookie.getValue()).getSubject()).filter(it -> suspensionRepository.canUseService(UUID.fromString(it)));
    } catch (JwtException e) {
      return Optional.empty();
    }
  }
}
