package com.twinfang.sejongcampus.evaluation.application.dto.request;

import com.twinfang.sejongcampus.evaluation.core.Opinion;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record OpinionRequest(
    @NotNull @Size(max = 1000, message = "1000자 이하로 적어 주세요.") String good,
    @NotNull @Size(max = 1000, message = "1000자 이하로 적어 주세요.") String improve,
    @NotNull @Size(max = 1000, message = "1000자 이하로 적어 주세요.") String extra,
    @NotNull Boolean secret,
    @NotNull Boolean anonymous) {

  public Opinion toOpinion() {
    return new Opinion(good, improve, extra, secret, anonymous);
  }
}
