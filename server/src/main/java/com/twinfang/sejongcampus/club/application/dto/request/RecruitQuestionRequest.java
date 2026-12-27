package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.core.RecruitQuestionKind;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.HashSet;
import java.util.List;
import java.util.UUID;

/** options는 고르는 질문에만 쓴다 */
public record RecruitQuestionRequest(
    @NotBlank(message = "질문을 적어 주세요.") @Size(max = 100, message = "질문은 100자까지 쓸 수 있어요.") String content,
    @NotNull(message = "답을 받는 방법을 골라 주세요.") RecruitQuestionKind kind,
    List<@NotBlank(message = "빈 보기를 채우거나 지워 주세요.") @Size(max = 50, message = "보기는 50자까지 쓸 수 있어요.") String> options,
    boolean required) {

  public RecruitQuestionRequest {
    content = content == null ? null : content.strip();
    options = options == null || kind == null || !kind.isChoice() ? List.of()
        : options.stream().map(option -> option == null ? "" : option.strip()).toList();
  }

  @AssertTrue(message = "보기는 2개부터 10개까지 적을 수 있어요.")
  public boolean isCountable() {
    return kind == null || !kind.isChoice() || (options.size() >= 2 && options.size() <= 10);
  }

  @AssertTrue(message = "같은 보기가 있어요. 서로 다르게 적어 주세요.")
  public boolean isDistinct() {
    return new HashSet<>(options).size() == options.size();
  }

  RecruitQuestion toQuestion() {
    return new RecruitQuestion(UUID.randomUUID(), content, kind, options, required);
  }
}
