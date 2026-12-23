package com.twinfang.sejongcampus.community.infrastructure.config;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.application.service.MemberService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

// 탈퇴한 회원의 남은 토큰은 401, 커뮤니티 이용에 동의하지 않은 회원은 403으로 막는다
@Component
@RequiredArgsConstructor
public class CommunityConsentInterceptor implements HandlerInterceptor {

  private final MemberService memberService;

  @Override
  public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
    UUID memberId = UUID.fromString(SecurityContextHolder.getContext().getAuthentication().getName());
    if (memberService.getMember(memberId).getCommunityConsentedAt() == null) {
      throw new CustomException(ErrorCode.COMMUNITY_CONSENT_REQUIRED);
    }
    return true;
  }
}
