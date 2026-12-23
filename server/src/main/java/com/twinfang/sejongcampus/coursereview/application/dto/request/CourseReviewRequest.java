package com.twinfang.sejongcampus.coursereview.application.dto.request;

import com.twinfang.sejongcampus.coursereview.core.ExamStyle;
import com.twinfang.sejongcampus.coursereview.core.Workload;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

public record CourseReviewRequest(
    @NotBlank @Size(max = 20) String courseNumber,
    @NotBlank(message = "교수님을 골라 주세요.") @Size(max = 50) String instructor,
    @NotNull @Min(1) @Max(5) Integer rating,
    @NotNull Workload workload,
    @NotNull ExamStyle exam,
    @NotBlank(message = "어떤 수업이었는지 적어 주세요.") @Size(max = 500, message = "500자 이하로 적어 주세요.") String content) {
}
