package com.twinfang.sejongcampus.club.application.dto.response;

import com.twinfang.sejongcampus.club.core.ClubJoinClosedBy;

/** 초대 링크가 없으면 path가 null이다. closedBy는 가입 신청 받기를 끈 까닭이고, 받고 있으면 null이다 */
public record ClubInviteResponse(String path, ClubJoinClosedBy closedBy) {
}
