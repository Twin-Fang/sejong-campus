package com.twinfang.sejongcampus.game.application.dto.response;

import com.twinfang.sejongcampus.game.core.GameType;
import java.time.Instant;
import java.util.UUID;

/** studentId와 studentName은 방을 연 학생이고 탈퇴했으면 null이다 */
public record AdminGameRoomResponse(UUID id, String code, String name, GameType game, String studentId, String studentName, int participantCount,
    int watcherCount, int reportCount, int spinCount, boolean closed, String closeReason, Instant createdAt) {
}
