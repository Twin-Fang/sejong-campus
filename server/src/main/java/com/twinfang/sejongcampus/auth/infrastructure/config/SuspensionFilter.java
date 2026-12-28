package com.twinfang.sejongcampus.auth.infrastructure.config;

import com.twinfang.sejongcampus.member.application.service.PresenceRecorder;
import com.twinfang.sejongcampus.member.infrastructure.repository.SuspensionRepository;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpMethod;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.security.web.servlet.util.matcher.PathPatternRequestMatcher;
import org.springframework.security.web.util.matcher.RequestMatcher;
import org.springframework.web.filter.OncePerRequestFilter;

// 토큰은 만료될 때까지 유효해서, 이미 로그인한 학생도 바로 막도록 요청마다 정지됐거나 탈퇴했는지 본다.
// 401로 답해 화면이 로그인으로 보내고, 까닭은 로그인할 때 알린다. 빈으로 두면 모든 요청에 한 번 더 걸려 여기서만 만든다
@RequiredArgsConstructor
public class SuspensionFilter extends OncePerRequestFilter {

  // 행사 신청은 한꺼번에 몰려서 DB를 읽지 않는다. 신청하기 전에 행사 화면을 열 때 이 필터를 지나야 하고, 저장할 때 정지됐는지 다시 본다
  private static final RequestMatcher EVENT_ENTRY =
      PathPatternRequestMatcher.withDefaults().matcher(HttpMethod.POST, "/api/events/{id}/entries");

  private final SuspensionRepository suspensionRepository;
  private final AuthErrorResponseWriter authErrorResponseWriter;
  private final PresenceRecorder presenceRecorder;

  @Override
  protected boolean shouldNotFilter(HttpServletRequest request) {
    return EVENT_ENTRY.matches(request);
  }

  @Override
  protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
      throws ServletException, IOException {
    if (SecurityContextHolder.getContext().getAuthentication() instanceof JwtAuthenticationToken token) {
      UUID memberId = UUID.fromString(token.getName());
      if (!suspensionRepository.canUseService(memberId)) {
        authErrorResponseWriter.commence(request, response, null);
        return;
      }
      presenceRecorder.record(memberId);
    }
    chain.doFilter(request, response);
  }
}
