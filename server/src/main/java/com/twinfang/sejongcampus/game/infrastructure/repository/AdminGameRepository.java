package com.twinfang.sejongcampus.game.infrastructure.repository;

import com.twinfang.sejongcampus.game.application.dto.response.AdminGameResponse;
import com.twinfang.sejongcampus.game.application.dto.response.AdminGameRoomDetailResponse.Participant;
import com.twinfang.sejongcampus.game.application.dto.response.AdminGameRoomDetailResponse.Report;
import com.twinfang.sejongcampus.game.application.dto.response.AdminGameRoomDetailResponse.Spin;
import com.twinfang.sejongcampus.game.application.dto.response.AdminGameRoomResponse;
import com.twinfang.sejongcampus.game.core.GameType;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 게임을 켜고 끄는 것과 관리자가 보는 방 */
@Repository
@RequiredArgsConstructor
public class AdminGameRepository {

  private static final int MAX_ROOMS = 200;
  private static final String ROOM = """
      SELECT r.id, r.code, r.name, r.game, m.student_id, m.name AS student_name, r.close_reason, r.created_at, 0 AS watcher_count,
        (SELECT count(*) FROM game_participant p WHERE p.room_id = r.id AND p.left_at IS NULL) AS participant_count,
        (SELECT count(*) FROM game_report t WHERE t.room_id = r.id) AS report_count,
        (SELECT count(*) FROM game_report t WHERE t.room_id = r.id AND t.handled_at IS NULL) AS open_report_count,
        (SELECT count(*) FROM game_spin s WHERE s.room_id = r.id) AS spin_count,
      """ + " " + GameRoomRepository.CLOSED + " AS closed FROM game_room r LEFT JOIN member m ON m.id = r.creator_id ";

  private final JdbcClient jdbcClient;

  public Set<GameType> findDisabled() {
    return jdbcClient.sql("SELECT game FROM game_setting WHERE NOT enabled").query(String.class).list().stream().map(GameType::valueOf)
        .collect(Collectors.toSet());
  }

  public void setEnabled(GameType game, boolean enabled) {
    jdbcClient.sql("""
            INSERT INTO game_setting (game, enabled) VALUES (:game, :enabled)
            ON CONFLICT (game) DO UPDATE SET enabled = :enabled, updated_at = now()""")
        .param("game", game.name()).param("enabled", enabled).update();
  }

  /** 그 게임을 하고 있는 방을 닫는다. 돌고 있으면 결과가 나온 뒤에 닫힌다 */
  public void closeAll(GameType game, String reason, String admin) {
    jdbcClient.sql("""
            UPDATE game_report t SET handled_at = now(), handled_by = :admin FROM game_room r
            WHERE r.id = t.room_id AND r.game = :game AND r.closed_at IS NULL AND t.handled_at IS NULL""")
        .param("game", game.name()).param("admin", admin).update();
    jdbcClient.sql("""
            UPDATE game_room r SET close_reason = :reason, version = version + 1,
              closed_at = greatest(clock_timestamp(), (SELECT max(s.ends_at) + INTERVAL '5 seconds' FROM game_spin s WHERE s.room_id = r.id))
            WHERE r.game = :game AND r.closed_at IS NULL""")
        .param("game", game.name()).param("reason", reason).update();
  }

  public AdminGameResponse count(GameType game, boolean enabled) {
    return jdbcClient.sql("""
            SELECT :game AS game, CAST(:enabled AS boolean) AS enabled,
              count(*) FILTER (WHERE today) AS today_room_count, coalesce(sum(people) FILTER (WHERE today), 0) AS today_participant_count,
              count(*) FILTER (WHERE NOT closed) AS open_room_count
            FROM (SELECT (r.created_at AT TIME ZONE 'Asia/Seoul')::date = (now() AT TIME ZONE 'Asia/Seoul')::date AS today,
                (SELECT count(*) FROM game_participant p WHERE p.room_id = r.id) AS people,
            """ + " " + GameRoomRepository.CLOSED + " AS closed FROM game_room r WHERE r.game = :game) rooms")
        .param("game", game.name()).param("enabled", enabled)
        .query(AdminGameResponse.class).single();
  }

  /** reportedOnly면 신고된 방을 처리 전인 것부터, 아니면 지금 열린 방을 나중에 연 것부터 준다 */
  public List<AdminGameRoomResponse> findRooms(boolean reportedOnly) {
    return jdbcClient.sql(ROOM + "WHERE " + (reportedOnly ? "EXISTS (SELECT 1 FROM game_report t WHERE t.room_id = r.id)" : "NOT " + GameRoomRepository.CLOSED)
            + " ORDER BY " + (reportedOnly ? "EXISTS (SELECT 1 FROM game_report t WHERE t.room_id = r.id AND t.handled_at IS NULL) DESC, " : "")
            + "r.created_at DESC, r.id LIMIT :limit")
        .param("limit", MAX_ROOMS).query(AdminGameRoomResponse.class).list();
  }

  public Optional<AdminGameRoomResponse> findRoom(UUID id) {
    return jdbcClient.sql(ROOM + "WHERE r.id = :id").param("id", id).query(AdminGameRoomResponse.class).optional();
  }

  public List<Participant> findParticipants(UUID roomId) {
    return jdbcClient.sql("""
            SELECT p.name AS nickname, m.student_id, m.name AS student_name, p.joined_at, p.left_at
            FROM game_participant p JOIN member m ON m.id = p.member_id WHERE p.room_id = :roomId ORDER BY p.joined_at, p.id""")
        .param("roomId", roomId).query(Participant.class).list();
  }

  public List<Spin> findSpins(UUID roomId) {
    return jdbcClient.sql("SELECT number, game, title, detail, starts_at FROM game_spin WHERE room_id = :roomId ORDER BY number DESC LIMIT 200")
        .param("roomId", roomId).query(Spin.class).list();
  }

  public List<Report> findReports(UUID roomId) {
    return jdbcClient.sql("""
            SELECT t.reason, t.detail, m.student_id, m.name AS student_name, t.created_at, t.handled_at, t.handled_by
            FROM game_report t JOIN member m ON m.id = t.member_id WHERE t.room_id = :roomId ORDER BY t.created_at DESC, t.id""")
        .param("roomId", roomId).query(Report.class).list();
  }

  public void close(UUID id, String reason) {
    jdbcClient.sql("UPDATE game_room SET closed_at = clock_timestamp(), close_reason = :reason, version = version + 1 WHERE id = :id")
        .param("id", id).param("reason", reason).update();
  }

  /** 처리한 신고가 있었는지 돌려준다 */
  public boolean handleReports(UUID roomId, String admin) {
    return jdbcClient.sql("UPDATE game_report SET handled_at = now(), handled_by = :admin WHERE room_id = :roomId AND handled_at IS NULL")
        .param("roomId", roomId).param("admin", admin).update() > 0;
  }

  /** 처리 전인 신고가 있고 아직 닫히지 않은 방의 수 */
  public long countReported() {
    return jdbcClient.sql("SELECT count(*) FROM game_room r WHERE EXISTS (SELECT 1 FROM game_report t WHERE t.room_id = r.id AND t.handled_at IS NULL) AND NOT " + GameRoomRepository.CLOSED)
        .query(Long.class).single();
  }
}
