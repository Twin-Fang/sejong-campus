package com.twinfang.sejongcampus.campus.application.dto.response;

import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import java.time.Instant;
import java.util.List;

// updatedAt·updatedBy는 관리자가 고친 적이 없으면 null이다
public record AdminCampusEventResponse(NoticeSummaryResponse notice, List<String> buildings, String start, String end,
    boolean timeKnown, boolean hidden, Instant updatedAt, String updatedBy) {
}
