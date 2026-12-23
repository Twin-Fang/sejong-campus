package com.twinfang.sejongcampus.recommend.application.dto.response;

import com.twinfang.sejongcampus.eligibility.core.Eligibility;
import com.twinfang.sejongcampus.eligibility.core.Verdict;
import com.twinfang.sejongcampus.notice.application.dto.response.NoticeSummaryResponse;
import java.util.List;

public record RecommendationResponse(NoticeSummaryResponse notice, boolean saved, Verdict verdict, String why,
    List<Eligibility.Condition> conditions) {
}
