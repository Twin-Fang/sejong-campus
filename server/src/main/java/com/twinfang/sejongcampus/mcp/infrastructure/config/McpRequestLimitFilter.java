package com.twinfang.sejongcampus.mcp.infrastructure.config;

import com.twinfang.sejongcampus.mcp.infrastructure.repository.McpRequestCountRepository;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.time.Duration;
import java.util.Arrays;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

/** 부르는 횟수와 저장할 수 없는 값을 막는다. 빈으로 두면 모든 요청에 걸려 McpSecurityConfig에서만 만든다 */
@RequiredArgsConstructor
public class McpRequestLimitFilter extends OncePerRequestFilter {

  private static final Duration MINUTE = Duration.ofMinutes(1);
  private static final Duration DAY = Duration.ofDays(1);
  private static final int TOOL_LIMIT = 60;
  // claude.ai와 ChatGPT는 여러 학생의 요청을 같은 주소에서 보내므로 넉넉하게 둔다
  private static final int OAUTH_LIMIT = 300;
  private static final int REGISTER_LIMIT = 30;
  private static final int REGISTER_DAILY_LIMIT = 1000;
  private static final int MAX_REGISTER_BYTES = 16 * 1024;

  private final McpRequestCountRepository countRepository;

  @Override
  protected boolean shouldNotFilter(HttpServletRequest request) {
    return request.getRequestURI().startsWith("/.well-known/");
  }

  @Override
  protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain) throws ServletException, IOException {
    if (request.getRequestURI().equals("/oauth2/register") && isTooLarge(request)) {
      response.setStatus(HttpStatus.CONTENT_TOO_LARGE.value());
      return;
    }
    if (hasNullCharacter(request)) {
      response.setStatus(HttpStatus.BAD_REQUEST.value());
      return;
    }
    if (!isAllowed(request)) {
      response.setStatus(HttpStatus.TOO_MANY_REQUESTS.value());
      response.setHeader(HttpHeaders.RETRY_AFTER, String.valueOf(MINUTE.toSeconds()));
      return;
    }
    chain.doFilter(request, response);
  }

  // 길이를 알리지 않은 본문은 얼마나 긴지 알 수 없어 받지 않는다
  private boolean isTooLarge(HttpServletRequest request) {
    return request.getContentLengthLong() < 0 || request.getContentLengthLong() > MAX_REGISTER_BYTES;
  }

  // PostgreSQL은 이 글자를 글과 jsonb에 담지 못해, 함께 저장되면 나중에 그 연결을 읽지 못한다
  private boolean hasNullCharacter(HttpServletRequest request) {
    return !request.getRequestURI().equals(McpAddress.ENDPOINT) && request.getParameterMap().values().stream().flatMap(Arrays::stream).anyMatch(it -> it.indexOf('\0') >= 0);
  }

  private boolean isAllowed(HttpServletRequest request) {
    String address = request.getRemoteAddr();
    if (request.getRequestURI().equals(McpAddress.ENDPOINT)) {
      Authentication student = SecurityContextHolder.getContext().getAuthentication();
      return student == null || countRepository.increase("tool:" + student.getName(), MINUTE) <= TOOL_LIMIT;
    }
    if (request.getRequestURI().equals("/oauth2/register")) {
      return countRepository.increase("register:" + address, MINUTE) <= REGISTER_LIMIT
          && countRepository.increase("register-day:" + address, DAY) <= REGISTER_DAILY_LIMIT;
    }
    return countRepository.increase("oauth:" + address, MINUTE) <= OAUTH_LIMIT;
  }
}
