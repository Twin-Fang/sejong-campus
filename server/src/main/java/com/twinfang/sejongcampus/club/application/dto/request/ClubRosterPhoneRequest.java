package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.ClubPhone;
import jakarta.validation.constraints.Pattern;

/** 관리자가 고치는 전화번호. 비우면 지운다 */
public record ClubRosterPhoneRequest(
    @Pattern(regexp = "01\\d{8,9}", message = "전화번호를 010-0000-0000처럼 적어 주세요.") String phone) {

  public ClubRosterPhoneRequest {
    phone = phone == null || phone.isBlank() ? null : ClubPhone.normalize(phone);
  }
}
