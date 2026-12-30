package com.twinfang.sejongcampus.admin.infrastructure.config;

import com.twinfang.sejongcampus.admin.application.service.CurrentAdminService;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.util.Arrays;
import lombok.RequiredArgsConstructor;
import org.springframework.core.annotation.AnnotatedElementUtils;
import org.springframework.stereotype.Component;
import org.springframework.web.method.HandlerMethod;
import org.springframework.web.servlet.HandlerInterceptor;

// 토큰에 권한을 담지 않고 요청마다 읽어, 권한을 빼면 이미 로그인한 관리자도 바로 막는다
@Component
@RequiredArgsConstructor
public class AdminAccessInterceptor implements HandlerInterceptor {

  private final CurrentAdminService currentAdminService;

  @Override
  public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
    // 없는 주소는 컨트롤러가 아닌 것이 받아 404로 답한다
    if (!(handler instanceof HandlerMethod method)) {
      return true;
    }
    CurrentAdmin admin = currentAdminService.get(request.getUserPrincipal());
    AdminAccess access = AnnotatedElementUtils.findMergedAnnotation(method.getMethod(), AdminAccess.class);
    if (access == null) {
      access = AnnotatedElementUtils.findMergedAnnotation(method.getBeanType(), AdminAccess.class);
    }
    boolean allowed = admin.canDoEverything()
        || !method.hasMethodAnnotation(OwnerOnly.class) && access != null && (access.value().length == 0 || Arrays.stream(access.value()).anyMatch(admin::has));
    if (!allowed) {
      throw new CustomException(ErrorCode.ADMIN_NO_PERMISSION);
    }
    request.setAttribute(CurrentAdmin.ATTRIBUTE, admin);
    return true;
  }
}
