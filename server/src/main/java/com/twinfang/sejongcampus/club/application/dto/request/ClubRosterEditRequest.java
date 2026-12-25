package com.twinfang.sejongcampus.club.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** 전공이 정해지지 않았으면 track에 단과대를 적고 department를 비운다 */
public record ClubRosterEditRequest(
    @NotBlank(message = "계열을 적어 주세요.") @Size(max = 50, message = "계열을 50자까지 적어 주세요.") String track,
    @Size(max = 50, message = "학과를 50자까지 적어 주세요.") String department) {

  public ClubRosterEditRequest {
    track = track == null ? null : track.strip();
    department = department == null || department.isBlank() ? null : department.strip();
  }
}
