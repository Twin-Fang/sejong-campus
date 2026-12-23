package com.twinfang.sejongcampus.analysis.application.dto.request;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record AnalysisSaveRequest(@NotBlank String contentHash, @NotBlank String model, @NotNull @Valid AnalysisResult result) {
}
