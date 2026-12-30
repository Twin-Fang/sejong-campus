package com.twinfang.sejongcampus.club.application.dto.request;

import java.time.Instant;

/** at이 null이면 정한 시간을 비운다. 이미 알린 시간은 비울 수 없다 */
public record InterviewTimeRequest(Instant at) {
}
