package com.twinfang.sejongcampus.quiz.infrastructure.repository;

import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizReportResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizRoomDetailResponse.Player;
import com.twinfang.sejongcampus.quiz.application.dto.response.AdminQuizRoomResponse;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.support.PageableExecutionUtils;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 관리자가 보고 처리하는 퀴즈와 방 */
@Repository
@RequiredArgsConstructor
public class AdminQuizRepository {

  private static final int MAX_ROWS = 200;
  private static final String QUIZ = """
      SELECT * FROM (SELECT z.id, z.title, m.student_id, m.name AS student_name, z.completed, jsonb_array_length(z.questions) AS question_count,
        z.hidden_reason, z.created_at, z.updated_at,
        (SELECT count(*) FROM quiz_room r WHERE r.quiz_id = z.id) AS room_count,
        (SELECT count(*) FROM quiz_report p WHERE p.quiz_id = z.id) AS report_count,
        (SELECT count(*) FROM quiz_report p WHERE p.quiz_id = z.id AND p.handled_at IS NULL) AS open_report_count
      FROM quiz z JOIN member m ON m.id = z.owner_id) v
      """;
  private static final String ROOM = """
      SELECT * FROM (SELECT t.id, t.code, t.name, t.quiz_id, t.quiz_title, m.student_id, m.name AS student_name, t.nickname_allowed, t.host_plays, t.phase,
        t.round, t.number, t.question_count, t.close_reason, t.created_at, 0 AS watcher_count,
        (SELECT count(*) FROM quiz_player p WHERE p.room_id = t.id AND p.round = t.round) AS player_count,
        (SELECT count(*) FROM quiz_report p WHERE p.room_id = t.id) AS report_count,
        (SELECT count(*) FROM quiz_report p WHERE p.room_id = t.id AND p.handled_at IS NULL) AS open_report_count
      FROM """ + " " + QuizRoomRepository.STATES + "LEFT JOIN member m ON m.id = t.host_id WHERE t.round = t.current_round) v ";

  private final JdbcClient jdbcClient;

  public record ReportedTarget(UUID id, boolean room) {
  }

  /** keyword는 제목이나 학번, 이름의 일부다. 신고된 것은 처리 전인 것부터 준다 */
  public List<AdminQuizResponse> findQuizzes(boolean reportedOnly, boolean hiddenOnly, String keyword) {
    return jdbcClient.sql(QUIZ + "WHERE strpos(lower(v.title || ' ' || v.student_id || ' ' || v.student_name), lower(:keyword)) > 0"
            + (reportedOnly ? " AND v.report_count > 0" : "") + (hiddenOnly ? " AND v.hidden_reason IS NOT NULL" : "")
            + " ORDER BY " + (reportedOnly ? "v.open_report_count > 0 DESC, " : "") + "v.updated_at DESC, v.id LIMIT :limit")
        .param("keyword", keyword).param("limit", MAX_ROWS).query(AdminQuizResponse.class).list();
  }

  public Optional<AdminQuizResponse> findQuiz(UUID id) {
    return jdbcClient.sql(QUIZ + "WHERE v.id = :id").param("id", id).query(AdminQuizResponse.class).optional();
  }

  /** reportedOnly면 신고된 방을 처리 전인 것부터, 아니면 지금 열린 방을 나중에 연 것부터 준다 */
  public List<AdminQuizRoomResponse> findRooms(boolean reportedOnly) {
    return jdbcClient.sql(ROOM + (reportedOnly ? "WHERE v.report_count > 0 ORDER BY v.open_report_count > 0 DESC, " : "WHERE v.phase <> 'CLOSED' ORDER BY ")
            + "v.created_at DESC, v.id LIMIT :limit")
        .param("limit", MAX_ROWS).query(AdminQuizRoomResponse.class).list();
  }

  public Optional<AdminQuizRoomResponse> findRoom(UUID id) {
    return jdbcClient.sql(ROOM + "WHERE v.id = :id").param("id", id).query(AdminQuizRoomResponse.class).optional();
  }

  public List<Player> findPlayers(UUID roomId) {
    return jdbcClient.sql("""
            SELECT p.round, p.name, m.student_id, m.name AS student_name, p.joined_at, p.left_at,
              (SELECT count(*) FROM quiz_answer a WHERE a.player_id = p.id AND a.correct) AS correct_count
            FROM quiz_player p JOIN member m ON m.id = p.member_id WHERE p.room_id = :roomId ORDER BY p.round DESC, p.joined_at, p.id LIMIT 1000""")
        .param("roomId", roomId).query(Player.class).list();
  }

  /** targetId는 퀴즈나 방의 id다 */
  public List<AdminQuizReportResponse> findReports(UUID targetId) {
    return jdbcClient.sql("""
            SELECT p.reason, p.detail, m.student_id, m.name AS student_name, p.created_at, p.handled_at, p.handled_by
            FROM quiz_report p JOIN member m ON m.id = p.member_id WHERE :targetId IN (p.room_id, p.quiz_id) ORDER BY p.created_at DESC, p.id""")
        .param("targetId", targetId).query(AdminQuizReportResponse.class).list();
  }

  /** 신고된 퀴즈와 방을 나중에 신고된 것부터 준다. open이면 처리 전인 신고가 있는 것이다 */
  public Page<ReportedTarget> findReported(boolean open, Pageable pageable) {
    String reported = " FROM quiz_report GROUP BY quiz_id, room_id HAVING bool_or(handled_at IS NULL) = :open";
    List<ReportedTarget> targets = jdbcClient.sql("SELECT coalesce(room_id, quiz_id) AS id, room_id IS NOT NULL AS room" + reported
            + " ORDER BY max(created_at) DESC, 1 LIMIT :limit OFFSET :offset")
        .param("open", open).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset()).query(ReportedTarget.class).list();
    return PageableExecutionUtils.getPage(targets, pageable,
        () -> jdbcClient.sql("SELECT count(*) FROM (SELECT 1" + reported + ") t").param("open", open).query(Long.class).single());
  }

  /** 처리한 신고가 있었는지 돌려준다 */
  public boolean handleReports(UUID targetId, String admin) {
    return jdbcClient.sql("UPDATE quiz_report SET handled_at = now(), handled_by = :admin WHERE :targetId IN (room_id, quiz_id) AND handled_at IS NULL")
        .param("targetId", targetId).param("admin", admin).update() > 0;
  }

  /** reason이 null이면 되돌린다 */
  public void setHidden(UUID quizId, String reason) {
    jdbcClient.sql("UPDATE quiz SET hidden_reason = :reason WHERE id = :id").param("id", quizId).param("reason", reason).update();
  }

  public void closeRoom(UUID id, String reason) {
    jdbcClient.sql("UPDATE quiz_room SET closed_at = clock_timestamp(), close_reason = :reason, version = version + 1 WHERE id = :id")
        .param("id", id).param("reason", reason).update();
  }

  /** 이 퀴즈로 연 방을 닫는다. openOnly면 이미 끝난 방은 퀴즈를 되돌렸을 때 지난 결과가 다시 보이게 둔다 */
  public void closeRooms(UUID quizId, String reason, boolean openOnly) {
    jdbcClient.sql("""
            UPDATE quiz_room r SET closed_at = clock_timestamp(), close_reason = :reason, version = version + 1
            WHERE r.quiz_id = :quizId AND r.close_reason IS NULL"""
            + (openOnly ? " " + """
            AND r.closed_at IS NULL AND r.host_seen_at > clock_timestamp() - INTERVAL '3 minutes'
              AND EXISTS (SELECT 1 FROM quiz_round d WHERE d.room_id = r.id AND d.round = r.current_round AND d.finished_at IS NULL)""" : ""))
        .param("quizId", quizId).param("reason", reason).update();
  }

  /** 처리 전인 신고가 있는 퀴즈와 방의 수 */
  public long countReported() {
    return jdbcClient.sql("SELECT count(DISTINCT coalesce(room_id, quiz_id)) FROM quiz_report WHERE handled_at IS NULL").query(Long.class).single();
  }
}
