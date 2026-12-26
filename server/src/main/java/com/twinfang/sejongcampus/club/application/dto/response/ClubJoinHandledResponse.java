package com.twinfang.sejongcampus.club.application.dto.response;

/** 승인하거나 거절한 학생 수. 그사이 취소했거나 다른 사람이 처리한 신청은 빠진다 */
public record ClubJoinHandledResponse(int handled) {
}
