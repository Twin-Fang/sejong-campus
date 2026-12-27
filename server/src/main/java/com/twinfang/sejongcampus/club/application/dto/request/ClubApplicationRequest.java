package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.ClubGrade;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/** 0.70.0 앱은 grade 없이 직접 적은 role을 보낸다. 앱의 최소 버전을 0.72.0으로 올린 뒤 role을 지운다 */
public record ClubApplicationRequest(
    @NotNull(message = "동아리를 골라 주세요.") UUID clubId,
    ClubGrade grade,
    @Size(max = 20, message = "맡은 일은 20자까지 쓸 수 있어요.") String role,
    @NotBlank(message = "운영진인지 확인할 수 있는 내용을 적어 주세요.") @Size(max = 500, message = "확인할 내용은 500자까지 쓸 수 있어요.") String evidence) {

  @AssertTrue(message = "권한을 골라 주세요.")
  public boolean isGradeOrRoleGiven() {
    return grade != null || (role != null && !role.isBlank());
  }
}
