package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.RecruitAnswer;
import java.time.Instant;
import java.util.List;

/** 내가 낸 신청서. submittedAt이 null이면 운영진이 취소해 참가비 기록만 남은 것이다. payment는 참가비가 없으면 null이다 */
public record MyEventApplicationResponse(Instant submittedAt, List<RecruitAnswer> answers, ClubEventPaymentResponse payment) {
}
