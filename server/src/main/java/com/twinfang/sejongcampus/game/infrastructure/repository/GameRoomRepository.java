package com.twinfang.sejongcampus.game.infrastructure.repository;

import com.twinfang.sejongcampus.game.application.dto.response.GamePulseResponse;
import com.twinfang.sejongcampus.game.application.dto.response.GameRoomResponse.History;
import com.twinfang.sejongcampus.game.core.GameResult;
import com.twinfang.sejongcampus.game.core.GameSetup;
import com.twinfang.sejongcampus.game.core.GameType;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;
import tools.jackson.databind.json.JsonMapper;

/** 서버가 둘이어도 시각이 어긋나지 않게 모든 때를 DB의 시계로 정한다 */
@Repository
@RequiredArgsConstructor
public class GameRoomRepository {

  /** 마지막으로 돌리고 24시간이 지났거나, 닫기로 한 때가 됐다 */
  static final String CLOSED = "(r.active_at < clock_timestamp() - INTERVAL '24 hours' OR coalesce(r.closed_at <= clock_timestamp(), FALSE))";
  private static final int MAX_HISTORY = 50;

  private final JdbcClient jdbcClient;
  private final JsonMapper jsonMapper;

  public record RoomRow(UUID id, String code, String name, GameType game, GameSetup setup, long version, boolean closed, String closeReason,
      boolean resultCleared, Instant now) {
  }

  public record ParticipantRow(UUID id, UUID memberId, String name) {
  }

  public record SpinRow(int number, GameType game, GameResult result, String title, String detail, Instant startsAt, Instant endsAt) {
  }

  /** 코드가 겹치면 비어 있다 */
  public Optional<UUID> create(String code, String name, GameType game, GameSetup setup, UUID creatorId) {
    return jdbcClient.sql("""
            INSERT INTO game_room (code, name, game, setup, creator_id)
            VALUES (:code, :name, :game, CAST(:setup AS jsonb), :creatorId) ON CONFLICT (code) DO NOTHING RETURNING id""")
        .param("code", code).param("name", name).param("game", game.name()).param("setup", jsonMapper.writeValueAsString(setup))
        .param("creatorId", creatorId)
        .query(UUID.class).optional();
  }

  public void lock(UUID id) {
    jdbcClient.sql("SELECT id FROM game_room WHERE id = :id FOR UPDATE").param("id", id).query(UUID.class).optional();
  }

  public Optional<RoomRow> find(UUID id) {
    return jdbcClient.sql("SELECT r.*, " + CLOSED + " AS closed, clock_timestamp() AS now FROM game_room r WHERE r.id = :id")
        .param("id", id)
        .query((rs, row) -> new RoomRow(rs.getObject("id", UUID.class), rs.getString("code"), rs.getString("name"),
            GameType.valueOf(rs.getString("game")), jsonMapper.readValue(rs.getString("setup"), GameSetup.class), rs.getLong("version"),
            rs.getBoolean("closed"), rs.getString("close_reason"), rs.getBoolean("result_cleared"), instant(rs, "now")))
        .optional();
  }

  public Optional<UUID> findOpenByCode(String code) {
    return jdbcClient.sql("SELECT r.id FROM game_room r WHERE r.code = :code AND NOT " + CLOSED).param("code", code).query(UUID.class).optional();
  }

  public Optional<GamePulseResponse> findPulse(UUID id, int watcherCount) {
    return jdbcClient.sql("SELECT r.version, " + CLOSED + " AS closed, CAST(:watcherCount AS int) AS watcher_count FROM game_room r WHERE r.id = :id")
        .param("id", id).param("watcherCount", watcherCount)
        .query(GamePulseResponse.class).optional();
  }

  public void touch(UUID id) {
    jdbcClient.sql("UPDATE game_room SET version = version + 1 WHERE id = :id").param("id", id).update();
  }

  public void changeSetup(UUID id, GameType game, GameSetup setup) {
    jdbcClient.sql("UPDATE game_room SET game = :game, setup = CAST(:setup AS jsonb), result_cleared = TRUE, version = version + 1 WHERE id = :id")
        .param("id", id).param("game", game.name()).param("setup", jsonMapper.writeValueAsString(setup))
        .update();
  }

  /** 지금 있는 사람을 들어온 차례로 준다. 첫 사람이 방장이다 */
  public List<ParticipantRow> findParticipants(UUID roomId) {
    return jdbcClient.sql("SELECT id, member_id, name FROM game_participant WHERE room_id = :roomId AND left_at IS NULL ORDER BY joined_at, id")
        .param("roomId", roomId).query(ParticipantRow.class).list();
  }

  /** 나갔다가 다시 들어오면 새로 들어온 차례가 된다 */
  public void join(UUID roomId, UUID memberId, String name) {
    jdbcClient.sql("""
            INSERT INTO game_participant (room_id, member_id, name) VALUES (:roomId, :memberId, :name)
            ON CONFLICT (room_id, member_id) DO UPDATE SET name = :name, joined_at = clock_timestamp(), left_at = NULL""")
        .param("roomId", roomId).param("memberId", memberId).param("name", name)
        .update();
  }

  public void leave(UUID roomId, UUID memberId) {
    jdbcClient.sql("UPDATE game_participant SET left_at = now() WHERE room_id = :roomId AND member_id = :memberId AND left_at IS NULL")
        .param("roomId", roomId).param("memberId", memberId).update();
  }

  public Optional<SpinRow> findLastSpin(UUID roomId) {
    return jdbcClient.sql("SELECT * FROM game_spin WHERE room_id = :roomId ORDER BY number DESC LIMIT 1").param("roomId", roomId)
        .query((rs, row) -> toSpin(rs)).optional();
  }

  /** 돌기 시작한 결과만 찾는다 */
  public Optional<SpinRow> findStartedSpin(UUID roomId, int number) {
    return jdbcClient.sql("SELECT * FROM game_spin WHERE room_id = :roomId AND number = :number AND starts_at <= clock_timestamp()")
        .param("roomId", roomId).param("number", number)
        .query((rs, row) -> toSpin(rs)).optional();
  }

  /** 돌기 시작한 결과를 나중 것부터 준다 */
  public List<History> findHistory(UUID roomId) {
    return jdbcClient.sql("""
            SELECT number, game, title, detail FROM game_spin
            WHERE room_id = :roomId AND starts_at <= clock_timestamp() ORDER BY number DESC LIMIT :limit""")
        .param("roomId", roomId).param("limit", MAX_HISTORY).query(History.class).list();
  }

  /** leadMillis 뒤에 모두의 화면이 함께 움직이기 시작한다 */
  public void spin(UUID roomId, int number, GameType game, GameResult result, long leadMillis) {
    jdbcClient.sql("""
            WITH clock AS (SELECT clock_timestamp() + CAST(:lead AS bigint) * INTERVAL '1 millisecond' AS starts_at),
              room AS (UPDATE game_room SET version = version + 1, result_cleared = FALSE, active_at = clock_timestamp() WHERE id = :roomId)
            INSERT INTO game_spin (room_id, number, game, result, title, detail, starts_at, ends_at)
            SELECT :roomId, :number, :game, CAST(:result AS jsonb), :title, :detail, starts_at,
              starts_at + CAST(:spinning AS bigint) * INTERVAL '1 millisecond' FROM clock""")
        .param("roomId", roomId).param("number", number).param("game", game.name()).param("result", jsonMapper.writeValueAsString(result))
        .param("title", result.title()).param("detail", result.detail()).param("lead", leadMillis)
        .param("spinning", game.getSpinning().toMillis())
        .update();
  }

  // 방의 이름과 항목은 바뀔 수 있어서, 처리가 끝난 뒤에 같은 학생이 다시 신고하면 처리 전으로 되돌린다
  public void report(UUID roomId, UUID memberId, String reason, String detail) {
    jdbcClient.sql("""
            INSERT INTO game_report (room_id, member_id, reason, detail) VALUES (:roomId, :memberId, :reason, :detail)
            ON CONFLICT (room_id, member_id) DO UPDATE
              SET reason = EXCLUDED.reason, detail = EXCLUDED.detail, created_at = now(), handled_at = NULL, handled_by = NULL
              WHERE game_report.handled_at IS NOT NULL""")
        .param("roomId", roomId).param("memberId", memberId).param("reason", reason).param("detail", detail)
        .update();
  }

  /** 닫힌 방을 지운다. 신고된 방은 확인할 수 있게 30일 동안 더 둔다 */
  public void deleteOld() {
    jdbcClient.sql("""
            DELETE FROM game_room r WHERE r.active_at < now() - INTERVAL '30 days'
              OR (r.active_at < now() - INTERVAL '24 hours' AND NOT EXISTS (SELECT 1 FROM game_report t WHERE t.room_id = r.id))""").update();
  }

  private SpinRow toSpin(ResultSet rs) throws SQLException {
    return new SpinRow(rs.getInt("number"), GameType.valueOf(rs.getString("game")), jsonMapper.readValue(rs.getString("result"), GameResult.class),
        rs.getString("title"), rs.getString("detail"), instant(rs, "starts_at"), instant(rs, "ends_at"));
  }

  private static Instant instant(ResultSet rs, String column) throws SQLException {
    Timestamp value = rs.getTimestamp(column);
    return value == null ? null : value.toInstant();
  }
}
