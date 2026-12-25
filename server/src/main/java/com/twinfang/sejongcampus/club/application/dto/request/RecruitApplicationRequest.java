package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** 답하지 않은 질문은 빼거나 values를 비워서 보낸다 */
public record RecruitApplicationRequest(
    @NotNull(message = "질문에 답해 주세요.") @Size(max = 10, message = "질문은 10개까지예요.") List<@NotNull @Valid Answer> answers) {

  /** 답의 길이와 보기는 질문을 보고 확인한다 */
  public record Answer(@NotNull UUID questionId, @NotNull @Size(max = 10, message = "보기는 10개까지예요.") List<@NotNull String> values) {
  }

  /** 빈 답은 뺀다 */
  public List<RecruitAnswer> toAnswers() {
    return answers.stream()
        .map(it -> new RecruitAnswer(it.questionId(), it.values().stream().map(String::strip).filter(value -> !value.isEmpty()).distinct().toList()))
        .filter(it -> !it.values().isEmpty()).toList();
  }
}
