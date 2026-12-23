package com.twinfang.sejongcampus.analysis.application.dto.response;

import java.time.LocalDate;
import java.util.UUID;

// contentHash는 결과를 저장할 때 그대로 돌려받는다
public record AnalysisTargetResponse(UUID id, String title, String content, LocalDate publishedAt, String contentHash) {
}
