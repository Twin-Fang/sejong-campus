package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.ClubApplicationStatus;
import com.twinfang.sejongcampus.club.core.ClubGrade;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** grade는 승인할 때 줄 권한이다. 신청한 권한과 달라도 된다 */
public record ClubApplicationStatusRequest(
    @NotNull(message = "처리할 상태를 골라 주세요.") ClubApplicationStatus status,
    ClubGrade grade,
    @Size(max = 200, message = "이유는 200자까지 쓸 수 있어요.") String rejectReason) {

  @AssertTrue(message = "승인할지 돌려보낼지 골라 주세요.")
  public boolean isHandled() {
    return status != ClubApplicationStatus.PENDING;
  }

  @AssertTrue(message = "승인할 권한을 골라 주세요.")
  public boolean isGraded() {
    return status != ClubApplicationStatus.APPROVED || grade != null;
  }

  @AssertTrue(message = "돌려보내는 이유를 적어 주세요.")
  public boolean isReasoned() {
    return status != ClubApplicationStatus.REJECTED || (rejectReason != null && !rejectReason.isBlank());
  }
}
