package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.HashSet;
import java.util.List;

/** closesAt이 null이면 마감이 없다 */
public record ClubPollRequest(
    @NotBlank(message = "질문을 적어 주세요.") @Size(max = 100, message = "질문은 100자까지 쓸 수 있어요.") String question,
    @NotNull(message = "보기를 2개 이상 적어 주세요.") @Size(min = 2, max = 10, message = "보기는 2개부터 10개까지 적을 수 있어요.")
    List<@NotBlank(message = "빈 보기를 채우거나 지워 주세요.") @Size(max = 50, message = "보기는 50자까지 쓸 수 있어요.") String> options,
    boolean multiple,
    boolean anonymous,
    Instant closesAt) {

  public ClubPollRequest {
    options = options == null ? null : options.stream().map(option -> option == null ? null : option.strip()).toList();
  }

  @AssertTrue(message = "같은 보기가 있어요. 서로 다르게 적어 주세요.")
  public boolean isDistinct() {
    return options == null || new HashSet<>(options).size() == options.size();
  }
}
