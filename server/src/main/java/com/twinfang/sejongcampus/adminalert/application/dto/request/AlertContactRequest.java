package com.twinfang.sejongcampus.adminalert.application.dto.request;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** 메일과 학번은 비워 둘 수 있지만, 켠 방법에는 있어야 한다 */
public record AlertContactRequest(
    @NotBlank(message = "이름을 적어 주세요.") @Size(max = 30, message = "이름은 30자까지 적을 수 있어요.") String name,
    @NotNull @Email(message = "메일 주소를 다시 확인해 주세요.") @Size(max = 255, message = "메일 주소를 다시 확인해 주세요.") String email,
    @NotNull @Pattern(regexp = "\\s*[0-9A-Za-z]{0,20}\\s*", message = "학번을 다시 확인해 주세요.") String studentId,
    boolean mailEnabled, boolean pushEnabled) {

  @AssertTrue(message = "메일로 받으려면 메일 주소를 적어 주세요.")
  public boolean isMailReachable() {
    return !mailEnabled || email != null && !email.isBlank();
  }

  @AssertTrue(message = "앱으로 받으려면 학번을 적어 주세요.")
  public boolean isPushReachable() {
    return !pushEnabled || studentId != null && !studentId.isBlank();
  }
}
