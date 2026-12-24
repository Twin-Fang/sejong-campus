package com.twinfang.sejongcampus.graduate.application.dto.request;

import com.twinfang.sejongcampus.graduate.core.GraduateSchoolResult;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;

// 홈페이지 내용이 저장할 때와 같으면 result가 null이다
public record GraduateSchoolSaveRequest(@NotBlank String contentHash, @Valid GraduateSchoolResult result) {
}
