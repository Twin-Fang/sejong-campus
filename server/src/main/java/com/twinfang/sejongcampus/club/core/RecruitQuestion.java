package com.twinfang.sejongcampus.club.core;

import java.util.List;
import java.util.UUID;
import java.util.stream.IntStream;

/** 모집 지원서와 행사 참석 신청서의 질문. DB에 JSON으로 저장한다. options는 고르는 질문에만 있고 나머지는 빈 목록이다 */
public record RecruitQuestion(UUID id, String content, RecruitQuestionKind kind, List<String> options, boolean required) {

  /** 새로 만든 id는 빼고 질문이 모두 같은지 본다 */
  public static boolean isSame(List<RecruitQuestion> one, List<RecruitQuestion> other) {
    return one.size() == other.size() && IntStream.range(0, one.size()).allMatch(index -> one.get(index).isSame(other.get(index)));
  }

  private boolean isSame(RecruitQuestion other) {
    return content.equals(other.content) && kind == other.kind && options.equals(other.options) && required == other.required;
  }
}
