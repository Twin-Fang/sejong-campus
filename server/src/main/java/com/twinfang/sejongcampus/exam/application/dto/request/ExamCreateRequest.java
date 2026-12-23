package com.twinfang.sejongcampus.exam.application.dto.request;

import com.twinfang.sejongcampus.exam.core.ExamKind;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

public record ExamCreateRequest(
    @NotNull ExamKind kind,
    @NotBlank @Size(max = 20) String courseNumber,
    @NotBlank(message = "교수님을 골라 주세요.") @Size(max = 50) String instructor,
    @NotBlank(message = "어떤 자료인지 적어 주세요.") @Size(max = 500, message = "500자 이하로 적어 주세요.") String description,
    @NotEmpty(message = "파일을 하나 이상 올려 주세요.") List<@NotNull UUID> fileIds) {
}
