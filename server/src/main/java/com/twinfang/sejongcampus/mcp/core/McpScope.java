package com.twinfang.sejongcampus.mcp.core;

import java.util.Arrays;
import java.util.Collection;
import java.util.List;
import lombok.Getter;
import lombok.RequiredArgsConstructor;

/** 연결한 AI에 허용하는 범위. 새 기능의 도구를 더할 때 여기에 하나씩 더한다. description은 허용 화면에 그대로 보인다 */
@Getter
@RequiredArgsConstructor
public enum McpScope {
  QUIZ_READ("quiz:read", "내가 만든 퀴즈 보기"),
  QUIZ_WRITE("quiz:write", "퀴즈 초안을 만들고 내 퀴즈 고치기");

  private final String value;
  private final String description;

  public static List<String> all() {
    return Arrays.stream(values()).map(McpScope::getValue).toList();
  }

  public static List<String> describe(Collection<String> scopes) {
    return Arrays.stream(values()).filter(it -> scopes.contains(it.value)).map(McpScope::getDescription).toList();
  }
}
