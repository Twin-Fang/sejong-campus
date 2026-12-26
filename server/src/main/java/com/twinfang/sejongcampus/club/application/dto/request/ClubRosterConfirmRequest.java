package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

/** 붙임표와 띄어쓰기를 섞어 적어도 숫자만 남긴다 */
public record ClubRosterConfirmRequest(
    @NotBlank(message = "전화번호를 적어 주세요.")
    @Pattern(regexp = "01\\d{8,9}", message = "전화번호를 010-0000-0000처럼 적어 주세요.") String phone) {

  public ClubRosterConfirmRequest {
    phone = phone == null ? null : phone.replaceAll("[\\s-]", "");
  }
}
