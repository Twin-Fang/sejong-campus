package com.twinfang.sejongcampus.ecampus.application.dto.request;

import com.twinfang.sejongcampus.ecampus.core.CourseInfo;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import java.util.Map;

/** 바꿀 것만 보낸다. true면 보인다 */
public record CourseInfoRequest(@NotEmpty(message = "보일 정보를 골라 주세요.") Map<CourseInfo, @NotNull Boolean> info) {
}
