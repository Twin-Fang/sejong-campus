package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;

/** 참석 신청서. fee가 null이면 참가비를 받지 않는다 */
public record ClubEventFormRequest(
    @Size(max = 10, message = "질문은 10개까지 만들 수 있어요.") List<@NotNull(message = "질문을 적어 주세요.") @Valid RecruitQuestionRequest> questions,
    @Valid FeeRequest fee) {

  public ClubEventFormRequest {
    questions = questions == null ? List.of() : questions;
  }

  /** receipt가 참이면 송금 캡처를 받는다 */
  public record FeeRequest(
      @NotNull(message = "참가비를 적어 주세요.") @Min(value = 1, message = "참가비를 적어 주세요.")
      @Max(value = 1_000_000, message = "참가비는 100만 원까지 적을 수 있어요.") Integer amount,
      @NotBlank(message = "은행을 적어 주세요.") @Size(max = 20, message = "은행은 20자까지 쓸 수 있어요.") String bank,
      @NotBlank(message = "계좌번호를 적어 주세요.") @Size(max = 30, message = "계좌번호는 30자까지 쓸 수 있어요.")
      @Pattern(regexp = "[0-9 -]*", message = "계좌번호는 숫자와 -로 적어 주세요.") String accountNumber,
      @NotBlank(message = "예금주를 적어 주세요.") @Size(max = 20, message = "예금주는 20자까지 쓸 수 있어요.") String accountHolder,
      @NotNull(message = "참가비를 언제까지 보낼지 골라 주세요.") Instant until,
      boolean receipt) {
  }

  @AssertTrue(message = "질문을 넣거나 참가비를 받아 주세요.")
  public boolean isFilled() {
    return !questions.isEmpty() || fee != null;
  }

  public List<RecruitQuestion> toQuestions() {
    return questions.stream().map(RecruitQuestionRequest::toQuestion).toList();
  }
}
