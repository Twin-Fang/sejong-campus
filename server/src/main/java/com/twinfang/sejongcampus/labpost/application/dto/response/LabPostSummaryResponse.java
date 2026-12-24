package com.twinfang.sejongcampus.labpost.application.dto.response;

import com.twinfang.sejongcampus.labpost.core.LabPostType;
import com.twinfang.sejongcampus.labpost.core.LabTarget;
import com.twinfang.sejongcampus.labpost.core.RecruitState;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

// professorKey는 그 교수가 지금 교수 목록에 없으면 null이다. state는 홍보 글이면 null이다
public record LabPostSummaryResponse(UUID id, LabPostType type, String title, String professorKey, String professorName,
    List<String> departments, String researchField, List<LabTarget> targets, LocalDate startsOn, LocalDate endsOn,
    RecruitState state, String author, int commentCount, Instant createdAt) {
}
