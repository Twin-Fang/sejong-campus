package com.twinfang.sejongcampus.professor.application.dto.response;

import java.time.Instant;

// 저장된 교수가 없으면 null이다
public record ProfessorCollectedAtResponse(Instant collectedAt) {
}
