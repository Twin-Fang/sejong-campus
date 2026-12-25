package com.twinfang.sejongcampus.coursealias.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

// 과목 이름에는 /가 들어가기도 해서 주소가 아니라 본문으로 받는다
public record CourseAliasRequest(@NotBlank String courseName,
    @NotNull @Size(max = 20) List<@NotBlank @Size(max = 100) String> aliases) {
}
