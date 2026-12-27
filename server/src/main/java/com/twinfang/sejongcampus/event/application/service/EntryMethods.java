package com.twinfang.sejongcampus.event.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.event.core.EntryMethod;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 고를 수 있는 방식 모두 */
@Component
@RequiredArgsConstructor
public class EntryMethods {

  private final List<EntryMethod> methods;

  public EntryMethod get(String code) {
    return methods.stream().filter(it -> it.code().equals(code)).findFirst()
        .orElseThrow(() -> new CustomException(ErrorCode.INVALID_REQUEST, "어떻게 정할지 골라 주세요."));
  }

  public List<EntryMethod> all() {
    return methods;
  }
}
