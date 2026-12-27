package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.ClubGrade;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

public record ClubApplicationRequest(
    @NotNull(message = "동아리를 골라 주세요.") UUID clubId,
    @NotNull(message = "권한을 골라 주세요.") ClubGrade grade,
    @NotBlank(message = "운영진인지 확인할 수 있는 내용을 적어 주세요.") @Size(max = 500, message = "확인할 내용은 500자까지 쓸 수 있어요.") String evidence) {
}
