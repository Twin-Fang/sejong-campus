package com.twinfang.sejongcampus.event.application.dto.request;

import jakarta.validation.constraints.AssertTrue;
import java.util.UUID;

/** QR을 찍었으면 code를, 이름으로 찾았으면 명단의 entryId를 보낸다 */
public record EventCheckInRequest(String code, UUID entryId) {

  @AssertTrue(message = "QR을 찍거나 명단에서 골라 주세요.")
  public boolean isOneGiven() {
    return (code == null) != (entryId == null);
  }
}
