package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.ClubDivision;
import com.twinfang.sejongcampus.club.core.ClubKind;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record ClubBasicsRequest(
    @NotBlank(message = "동아리 이름을 적어 주세요.") @Size(max = 30, message = "동아리 이름은 30자까지 쓸 수 있어요.") String name,
    @NotNull(message = "분과를 골라 주세요.") ClubDivision division,
    @NotNull(message = "구분을 골라 주세요.") ClubKind kind,
    @NotBlank(message = "하는 일을 적어 주세요.") @Size(max = 30, message = "하는 일은 30자까지 쓸 수 있어요.") String activity,
    @Size(max = 30, message = "동아리방은 30자까지 쓸 수 있어요.") String room) {
}
