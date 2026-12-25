package com.twinfang.sejongcampus.club.application.dto.request;

import com.twinfang.sejongcampus.club.core.RecruitDecision;

/** decision이 null이면 정한 것을 되돌린다 */
public record RecruitDecisionRequest(RecruitDecision decision) {
}
