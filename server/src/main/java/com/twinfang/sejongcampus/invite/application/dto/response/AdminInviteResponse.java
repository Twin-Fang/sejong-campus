package com.twinfang.sejongcampus.invite.application.dto.response;

import java.time.Instant;
import java.util.UUID;

// 탈퇴한 학생이면 그 학생의 칸이 null이다. taken은 회수한 크레딧이고, 이미 썼으면 준 것보다 적다
public record AdminInviteResponse(UUID id, UUID inviterId, String inviterName, String inviterStudentId, int inviterAmount, int inviterTaken,
    UUID inviteeId, String inviteeName, String inviteeStudentId, int inviteeAmount, int inviteeTaken,
    Instant takenAt, String takenReason, Instant createdAt) {
}
