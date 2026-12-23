package com.twinfang.sejongcampus.search.application.dto.response;

import com.twinfang.sejongcampus.search.core.AnswerFeedbackReason;
import java.util.Map;

// comparing은 지금 두 답변을 비교하고 있는지다. 새 지침이 없거나 지금 지침과 같거나 비율이 0이면 false다. 선택 수는 지금 등록된 두 지침으로 만든 답만 센다
public record AnswerFeedbackSummaryResponse(long likes, long dislikes, Map<AnswerFeedbackReason, Long> reasons,
    boolean comparing, long currentChosen, long candidateChosen) {
}
