package com.twinfang.sejongcampus.appadmin.application.dto.response;

import java.util.UUID;

/** 등록하기 전에 맞는 학생인지 보여 줄 것 */
public record AppAdminCandidateResponse(UUID memberId, String studentId, String name, String major) {
}
