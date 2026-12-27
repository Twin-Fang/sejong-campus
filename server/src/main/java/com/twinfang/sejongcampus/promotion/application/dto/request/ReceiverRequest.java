package com.twinfang.sejongcampus.promotion.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record ReceiverRequest(
    @NotBlank(message = "받는 사람을 적어 주세요.") @Size(max = 20, message = "받는 사람은 20자까지 적을 수 있어요.") String name,
    @NotBlank(message = "연락처를 적어 주세요.") @Pattern(regexp = "0[0-9-]{8,12}", message = "연락처를 다시 확인해 주세요.") String phone,
    @NotBlank(message = "주소를 적어 주세요.") @Size(max = 100, message = "주소는 100자까지 적을 수 있어요.") String address) {

  // 받을 곳이 로그에 남지 않게 한다
  @Override
  public String toString() {
    return "ReceiverRequest[]";
  }
}
