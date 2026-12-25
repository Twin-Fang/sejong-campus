package com.twinfang.sejongcampus.professor.application.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

// 학과 페이지에 없는 값은 빈 문자열이다. 여러 학과에 속하면 department에 쉼표로 이어 적는다
public record ProfessorRequest(
    @NotBlank String name,
    @NotBlank String position,
    @NotBlank String department,
    @NotNull String major,
    @NotNull String researchField,
    @NotNull String office,
    @NotNull String degree,
    String homepageUrl,
    @NotBlank String sourceUrl,
    String phdkimUrl,
    @NotNull @Size(min = 768, max = 768) float[] embedding) {
}
