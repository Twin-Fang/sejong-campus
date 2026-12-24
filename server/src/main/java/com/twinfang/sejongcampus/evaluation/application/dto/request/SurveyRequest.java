package com.twinfang.sejongcampus.evaluation.application.dto.request;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

public record SurveyRequest(
    @NotBlank @Size(max = 50) String instructor,
    @NotEmpty @Size(max = 50) List<@Valid @NotNull Answer> answers,
    @NotNull @Size(max = 3) List<@NotNull @Size(max = 500, message = "500자 이하로 적어 주세요.") String> written) {

  public record Answer(int number, @NotBlank @Size(max = 10) String value) {
  }
}
