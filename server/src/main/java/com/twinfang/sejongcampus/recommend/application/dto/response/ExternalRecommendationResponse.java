package com.twinfang.sejongcampus.recommend.application.dto.response;

import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;

public record ExternalRecommendationResponse(NoticeSummaryResponse notice, boolean saved, String why) {
}
