package com.twinfang.sejongcampus.search.application.dto.response;

import com.twinfang.sejongcampus.search.core.AnswerFeedbackReason;
import java.util.Map;

// comparing은 새 지침이 등록돼 있는지다. 선택 수는 지금 등록된 두 지침으로 만든 답만 센다
public record AnswerFeedbackSummaryResponse(long likes, long dislikes, Map<AnswerFeedbackReason, Long> reasons,
    boolean comparing, long currentChosen, long candidateChosen) {
}
