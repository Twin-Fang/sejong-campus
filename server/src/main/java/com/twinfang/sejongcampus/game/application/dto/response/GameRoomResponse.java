package com.twinfang.sejongcampus.game.application.dto.response;

import com.twinfang.sejongcampus.game.core.GameResult;
import com.twinfang.sejongcampus.game.core.GameSetup;
import com.twinfang.sejongcampus.game.core.GameType;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 같이 하는 방. 학번, 실명, 프로필은 아무에게도 주지 않고 방에서 쓰는 이름만 준다. now는 서버의 시각이라 화면이 이 시각에 맞춰 움직인다.
 * code와 joined, host는 들어온 학생에게만 의미가 있다. closed면 이름과 결과를 주지 않고, closeReason은 방장에게만 준다.
 * spin은 지금 화면에 보일 결과이고, 아직 없거나 고른 것을 바꿨으면 null이다
 */
public record GameRoomResponse(UUID id, String code, String name, GameType game, long version, boolean closed, String closeReason,
    boolean joined, boolean host, int watcherCount, List<Participant> participants, GameSetup setup, int spinCount, Spin spin,
    List<History> history, Instant now) {

  /** id는 회원이 아니라 이 방의 참가자 id다 */
  public record Participant(UUID id, String name, boolean host, boolean mine) {
  }

  /** startsAt 전에는 result가 null이다 */
  public record Spin(int number, GameType game, Instant startsAt, Instant endsAt, GameResult result) {
  }

  public record History(int number, GameType game, String title, String detail) {
  }
}
