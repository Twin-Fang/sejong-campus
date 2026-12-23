package com.twinfang.sejongcampus.search.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record SearchRequest(
    @NotBlank(message = SearchRequest.MESSAGE) @Size(max = 300, message = SearchRequest.MESSAGE) String question) {

  static final String MESSAGE = "질문을 1자 이상 300자 이하로 적어 주세요.";
}
