package com.twinfang.sejongcampus.timetable.application.dto.request;

import jakarta.validation.constraints.NotBlank;

// 틀린 곳을 알려 주려고 파일을 글자 그대로 받아 직접 읽는다
public record CurriculumUploadRequest(@NotBlank String content) {
}
