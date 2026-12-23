package com.twinfang.sejongcampus.campus.application.dto.response;

import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import java.util.List;

// start·end는 분석 값 그대로다. 시각을 알면 2026-12-22T14:00, 모르면 2026-12-22
public record CampusEventResponse(NoticeSummaryResponse notice, List<String> buildings, String start, String end, boolean timeKnown) {
}
