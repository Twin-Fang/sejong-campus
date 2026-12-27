package com.twinfang.sejongcampus.official.application.dto.request;

import com.twinfang.sejongcampus.official.core.OfficialKind;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** 관리자가 만들거나 고치는 단체. leaderStudentId는 만들 때만 쓰고, 동아리는 introduction만 고친다 */
public record AdminOfficialRequest(
    @NotNull(message = "종류를 골라 주세요.") OfficialKind kind,
    @NotBlank(message = "단체 이름을 적어 주세요.") @Size(max = 30, message = "단체 이름은 30자까지 쓸 수 있어요.") String name,
    @NotNull @Size(max = 150, message = "소개는 150자까지 쓸 수 있어요.") String introduction,
    String leaderStudentId) {
}
