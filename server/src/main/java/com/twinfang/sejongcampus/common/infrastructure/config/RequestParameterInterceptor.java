package com.twinfang.sejongcampus.common.infrastructure.config;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.util.Arrays;
import org.springframework.web.servlet.HandlerInterceptor;

// DB가 받지 못하는 주소의 값을 컨트롤러마다 검사하지 않고 여기서 400으로 거절한다
public class RequestParameterInterceptor implements HandlerInterceptor {

  // JPA는 page와 size를 곱한 값이 int를 넘으면 예외를 던진다. 7자리면 size가 100이어도 넘지 않는다
  private static final int MAX_PAGE_LENGTH = 7;

  @Override
  public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
    String page = request.getParameter("page");
    if (page != null && page.length() > MAX_PAGE_LENGTH) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "페이지 번호를 더 작게 적어 주세요.");
    }
    if (request.getParameterMap().values().stream().flatMap(Arrays::stream).anyMatch(value -> value.indexOf('\0') >= 0)) {
      throw new CustomException(ErrorCode.INVALID_REQUEST, "쓸 수 없는 글자를 지우고 다시 시도해 주세요.");
    }
    return true;
  }
}
