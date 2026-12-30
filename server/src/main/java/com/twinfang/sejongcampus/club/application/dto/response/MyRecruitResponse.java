package com.twinfang.sejongcampus.club.application.dto.response;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.twinfang.sejongcampus.club.core.RecruitDecision;
import com.twinfang.sejongcampus.club.core.RecruitStatus;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.UUID;

/** 내가 낸 지원서 한 줄. result는 결과를 보내기 전에는 늘 null이다. answerNeeded면 면접할 수 있는 시간을 골라야 한다 */
public record MyRecruitResponse(UUID id, UUID clubId, String clubName, UUID postId, String title, LocalDate endsOn,
    @JsonFormat(pattern = "HH:mm") LocalTime endsTime, RecruitStatus recruitStatus,
    Instant submittedAt, RecruitDecision result, Instant resultSentAt,
    boolean documentPassed, boolean withdrawn, boolean answerNeeded, Instant interviewAt) {
}
