package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 다시 쓸 수 있는 지난 신청서의 질문 */
public record PastEventFormResponse(UUID eventId, String name, Instant startsAt, List<RecruitQuestion> questions) {
}
