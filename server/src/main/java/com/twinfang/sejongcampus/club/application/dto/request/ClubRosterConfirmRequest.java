package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.ClubPhone;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

/** 부원이 명부를 확인하며 적는 전화번호 */
public record ClubRosterConfirmRequest(
    @NotBlank(message = "전화번호를 적어 주세요.")
    @Pattern(regexp = "01\\d{8,9}", message = "전화번호를 010-0000-0000처럼 적어 주세요.") String phone) {

  public ClubRosterConfirmRequest {
    phone = ClubPhone.normalize(phone);
  }
}
