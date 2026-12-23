package com.twinfang.sejongcampus.notice.core;

import com.twinfang.sejongcampus.analysis.core.AnalysisResult;
import java.time.LocalDate;

public record ApplyPeriod(LocalDate start, LocalDate end) {

  public static ApplyPeriod from(AnalysisResult analysis) {
    return new ApplyPeriod(
        analysis.applyStart() == null ? null : LocalDate.parse(analysis.applyStart().date()),
        analysis.applyEnd() == null ? null : LocalDate.parse(analysis.applyEnd().date()));
  }
}
