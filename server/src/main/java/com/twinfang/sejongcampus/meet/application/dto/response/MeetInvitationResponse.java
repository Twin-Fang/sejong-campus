package com.twinfang.sejongcampus.meet.application.dto.response;

import java.util.UUID;

/** 초대 링크를 연 학생에게 들어가기 전에 보여 주는 것. meetId는 이미 들어가 있을 때만 있다 */
public record MeetInvitationResponse(String name, String creatorName, int participantCount, UUID meetId) {
}
