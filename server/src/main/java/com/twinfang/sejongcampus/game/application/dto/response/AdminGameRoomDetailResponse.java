package com.twinfang.sejongcampus.game.application.dto.response;

import com.twinfang.sejongcampus.game.core.GameSetup;
import com.twinfang.sejongcampus.game.core.GameType;
import java.time.Instant;
import java.util.List;

public record AdminGameRoomDetailResponse(AdminGameRoomResponse room, GameSetup setup, List<Participant> participants, List<Spin> spins,
    List<Report> reports) {

  public record Participant(String nickname, String studentId, String studentName, Instant joinedAt, Instant leftAt) {
  }

  public record Spin(int number, GameType game, String title, String detail, Instant startsAt) {
  }

  public record Report(String reason, String detail, String studentId, String studentName, Instant createdAt, Instant handledAt, String handledBy) {
  }
}
