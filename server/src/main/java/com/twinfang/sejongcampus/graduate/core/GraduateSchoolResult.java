package com.twinfang.sejongcampus.graduate.core;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult.ApplyDate;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.util.List;

// 대학원 홈페이지에서 읽은 값이다. 모양은 worker/app/graduate.py와 같고, 원문에서 확인하지 못한 날짜는 null이다
public record GraduateSchoolResult(
    @NotBlank String introduction,
    @NotNull List<String> departments,
    @NotNull List<@Valid Recruitment> recruitments,
    @NotBlank String admissionUrl,
    @NotBlank String introductionUrl) {

  public record Recruitment(@NotBlank String name, ApplyDate applyStart, ApplyDate applyEnd, ApplyDate examDate, ApplyDate resultDate) {
  }
}
