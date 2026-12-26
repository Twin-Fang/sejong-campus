package com.twinfang.sejongcampus.club.core;

import java.util.List;
import java.util.UUID;

/** 지원서의 질문. DB에 JSON으로 저장한다. options는 고르는 질문에만 있고 나머지는 빈 목록이다 */
public record RecruitQuestion(UUID id, String content, RecruitQuestionKind kind, List<String> options, boolean required) {

  public boolean isSame(RecruitQuestion other) {
    return content.equals(other.content) && kind == other.kind && options.equals(other.options) && required == other.required;
  }
}
