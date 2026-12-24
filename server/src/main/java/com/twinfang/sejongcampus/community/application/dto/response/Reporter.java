package com.twinfang.sejongcampus.community.application.dto.response;

import java.util.UUID;

/** 신고한 학생. 관리자에게만 준다. 신고한 뒤에 탈퇴했으면 이 값 자체가 null이다 */
public record Reporter(UUID memberId, String studentId, String name) {
}
