package com.twinfang.sejongcampus.quiz.infrastructure.repository;

import com.twinfang.sejongcampus.quiz.application.dto.request.QuizRoomSettings;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizHostingResponse;
import com.twinfang.sejongcampus.quiz.application.dto.response.QuizResultSummaryResponse;
import com.twinfang.sejongcampus.quiz.core.QuizFinishReason;
import com.twinfang.sejongcampus.quiz.core.QuizPhase;
import com.twinfang.sejongcampus.quiz.core.QuizQuestion;
import com.twinfang.sejongcampus.quiz.infrastructure.repository.QuizRepository.QuizRow;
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
public class QuizRoomRepository {

  /**
   * 방의 차례마다 지금의 단계를 시각으로 셈한 표. 아무도 보고 있지 않아도 때가 되면 끝난 것으로 읽힌다.
   * 관리자가 닫았거나 퀴즈를 숨겼으면 close_reason이 있다. 끝나고 24시간이 지나면 방은 닫히고 지난 결과에만 남는다.
   * completed_count는 정답까지 나온 문제의 수라서, 푸는 중에 끝낸 문제는 순위에 넣지 않는다
   */
  static final String STATES = """
      (SELECT r.id, r.code, r.name, r.quiz_id, r.quiz_title, jsonb_array_length(r.questions) AS question_count, r.host_id, r.nickname_allowed, r.host_plays,
         r.current_round, r.version, r.created_at, coalesce(r.close_reason, q.hidden_reason) AS close_reason, d.round, d.number, d.starts_at, d.ends_at,
         f.finished_at, coalesce(d.finish_reason, 'HOST_LOST') AS finish_reason, c.now, c.host_deadline,
         NOT r.host_left AND r.host_seen_at > c.now - INTERVAL '10 seconds' AS host_connected,
         CASE WHEN d.number = 0 THEN 0 WHEN d.ends_at <= LEAST(c.now, f.finished_at) THEN d.number ELSE d.number - 1 END AS completed_count,
         CASE WHEN r.closed_at IS NOT NULL OR q.hidden_reason IS NOT NULL THEN 'CLOSED'
           WHEN d.number = 0 THEN CASE WHEN c.host_deadline <= c.now THEN 'CLOSED' ELSE 'LOBBY' END
           WHEN f.finished_at <= c.now - INTERVAL '24 hours' THEN 'CLOSED'
           WHEN f.finished_at <= c.now THEN 'FINISHED'
           WHEN c.now < d.starts_at THEN 'READY'
           WHEN c.now < d.ends_at THEN 'QUESTION'
           ELSE 'REVEAL' END AS phase
       FROM quiz_room r JOIN quiz_round d ON d.room_id = r.id LEFT JOIN quiz q ON q.id = r.quiz_id
         CROSS JOIN LATERAL (SELECT clock_timestamp() AS now, r.host_seen_at + INTERVAL '3 minutes' AS host_deadline) c
         CROSS JOIN LATERAL (SELECT CASE WHEN d.number > 0 THEN LEAST(d.finished_at, c.host_deadline) END AS finished_at) f) t
      """;

  /** 표 t의 차례를 푼 사람마다의 순위. 끝난 문제만 센다 */
  private static final String RANKS = """
      (SELECT p.id, p.member_id, p.name, p.joined_at, s.correct_count, s.time_millis,
         rank() OVER (ORDER BY s.correct_count DESC, s.time_millis) AS rank,
         rank() OVER (ORDER BY s.previous_count DESC, s.previous_millis) AS previous_rank
       FROM quiz_player p CROSS JOIN LATERAL (
         SELECT count(*) AS correct_count, coalesce(sum(a.elapsed_millis), 0) AS time_millis,
           count(*) FILTER (WHERE a.number < t.completed_count) AS previous_count,
           coalesce(sum(a.elapsed_millis) FILTER (WHERE a.number < t.completed_count), 0) AS previous_millis
         FROM quiz_answer a WHERE a.player_id = p.id AND a.correct AND a.number <= t.completed_count) s
       WHERE p.room_id = t.id AND p.round = t.round) k
      """;

  private static final String PLAYER_COUNT = "(SELECT count(*) FROM quiz_player p WHERE p.room_id = t.id AND p.round = t.round)";

  private final JdbcClient jdbcClient;
  private final JsonMapper jsonMapper;

  public record RoomRow(UUID id, String code, String name, UUID quizId, String quizTitle, int questionCount, UUID hostId, boolean nicknameAllowed,
      boolean hostPlays, long version, String closeReason, int round, int number, Instant startsAt, Instant endsAt, Instant finishedAt,
      QuizFinishReason finishReason, int completedCount, QuizPhase phase, boolean hostConnected, Instant hostDeadline, int playerCount, int answeredCount,
      Instant now) {
  }

  /** admission은 학번의 앞 두 자리다 */
  public record PlayerRow(UUID id, UUID memberId, String name, String major, String admission) {
  }

  public record RankRow(UUID id, UUID memberId, String name, String major, String admission, int correctCount, long timeMillis, int rank,
      int previousRank) {
  }

  public record AnswerCount(int number, String answer, boolean correct, int count) {
  }

  public record MyAnswer(int number, String answer, boolean correct, long elapsedMillis) {
  }

  /** 코드가 겹치면 비어 있다 */
  public Optional<UUID> create(String code, QuizRow quiz, QuizRoomSettings settings) {
    return jdbcClient.sql("""
            WITH room AS (
              INSERT INTO quiz_room (code, name, quiz_id, quiz_title, questions, host_id, nickname_allowed, host_plays)
              VALUES (:code, :name, :quizId, :quizTitle, CAST(:questions AS jsonb), :hostId, :nicknameAllowed, :hostPlays)
              ON CONFLICT (code) DO NOTHING RETURNING id),
              round AS (INSERT INTO quiz_round (room_id, round) SELECT id, 1 FROM room)
            SELECT id FROM room""")
        .param("code", code).param("name", settings.name().strip()).param("quizId", quiz.id()).param("quizTitle", quiz.title())
        .param("questions", jsonMapper.writeValueAsString(quiz.questions())).param("hostId", quiz.ownerId())
        .param("nicknameAllowed", settings.nicknameAllowed()).param("hostPlays", settings.hostPlays())
        .query(UUID.class).optional();
  }

  public void lock(UUID id) {
    jdbcClient.sql("SELECT id FROM quiz_room WHERE id = :id FOR UPDATE").param("id", id).query(UUID.class).optional();
  }

  /** 지금 차례의 방 */
  public Optional<RoomRow> find(UUID id) {
    return find(id, "t.round = t.current_round", null);
  }

  /** 끝난 차례. 관리자가 닫았거나 숨긴 것과 한 문제도 끝나지 않은 것은 없는 것으로 본다 */
  public Optional<RoomRow> findFinished(UUID id, int round) {
    return find(id, "t.round = :round AND " + FINISHED, round);
  }

  private static final String FINISHED = "t.finished_at <= t.now AND t.completed_count > 0 AND t.close_reason IS NULL";

  private Optional<RoomRow> find(UUID id, String condition, Integer round) {
    JdbcClient.StatementSpec sql = jdbcClient.sql("SELECT t.*, " + PLAYER_COUNT + """
             AS player_count, (SELECT count(*) FROM quiz_player p JOIN quiz_answer a ON a.player_id = p.id AND a.number = t.number
                WHERE p.room_id = t.id AND p.round = t.round) AS answered_count
            FROM """ + " " + STATES + "WHERE t.id = :id AND " + condition).param("id", id);
    return (round == null ? sql : sql.param("round", round)).query(RoomRow.class).optional();
  }

  public Optional<UUID> findOpenByCode(String code) {
    return jdbcClient.sql("SELECT t.id FROM " + STATES + "WHERE t.code = :code AND t.round = t.current_round AND t.phase <> 'CLOSED'")
        .param("code", code).query(UUID.class).optional();
  }

  /** 이 학생이 방장이고 아직 끝나지 않은 방 */
  public List<QuizHostingResponse> findHosting(UUID hostId) {
    return jdbcClient.sql("SELECT t.id, t.name, t.quiz_title, t.phase, t.host_connected, t.host_deadline, t.now FROM " + STATES
            + "WHERE t.host_id = :hostId AND t.round = t.current_round AND t.phase NOT IN ('FINISHED', 'CLOSED') ORDER BY t.created_at DESC")
        .param("hostId", hostId).query(QuizHostingResponse.class).list();
  }

  public List<QuizQuestion> findQuestions(UUID id) {
    return QuizRepository.readQuestions(jsonMapper, jdbcClient.sql("SELECT questions FROM quiz_room WHERE id = :id").param("id", id).query(String.class).single());
  }

  public QuizQuestion findQuestion(UUID id, int number) {
    return jsonMapper.readValue(jdbcClient.sql("SELECT questions -> (CAST(:number AS int) - 1) FROM quiz_room WHERE id = :id").param("id", id).param("number", number)
        .query(String.class).single(), QuizQuestion.class);
  }

  public void touch(UUID id) {
    jdbcClient.sql("UPDATE quiz_room SET version = version + 1 WHERE id = :id").param("id", id).update();
  }

  public void changeSettings(UUID id, QuizRoomSettings settings) {
    jdbcClient.sql("""
            UPDATE quiz_room SET name = :name, nickname_allowed = :nicknameAllowed, host_plays = :hostPlays, version = version + 1 WHERE id = :id""")
        .param("id", id).param("name", settings.name().strip()).param("nicknameAllowed", settings.nicknameAllowed())
        .param("hostPlays", settings.hostPlays()).update();
  }

  /** 들어온 차례로 준다. 시작한 뒤에 나간 사람도 있다 */
  public List<PlayerRow> findPlayers(UUID id, int round) {
    return jdbcClient.sql("""
            SELECT p.id, p.member_id, p.name, m.major, left(m.student_id, 2) AS admission
            FROM quiz_player p JOIN member m ON m.id = p.member_id WHERE p.room_id = :id AND p.round = :round ORDER BY p.joined_at, p.id""")
        .param("id", id).param("round", round).query(PlayerRow.class).list();
  }

  public void join(UUID id, int round, UUID memberId, String name) {
    jdbcClient.sql("INSERT INTO quiz_player (room_id, round, member_id, name) VALUES (:id, :round, :memberId, :name)")
        .param("id", id).param("round", round).param("memberId", memberId).param("name", name).update();
  }

  public void comeBack(UUID id, UUID memberId) {
    jdbcClient.sql("""
            UPDATE quiz_player p SET left_at = NULL FROM quiz_room r
            WHERE r.id = :id AND p.room_id = r.id AND p.round = r.current_round AND p.member_id = :memberId AND p.left_at IS NOT NULL""")
        .param("id", id).param("memberId", memberId).update();
  }

  public void leave(UUID playerId) {
    jdbcClient.sql("UPDATE quiz_player SET left_at = clock_timestamp() WHERE id = :id AND left_at IS NULL").param("id", playerId).update();
  }

  public void removePlayer(UUID playerId) {
    jdbcClient.sql("DELETE FROM quiz_player WHERE id = :id").param("id", playerId).update();
  }

  /** 방장이 보고 있다고 적는다. 3분이 지났으면 이미 끝난 것이라 적지 않는다. 1초마다 불려서 3초 안에 적었으면 다시 쓰지 않는다 */
  public boolean seeHost(UUID id, UUID hostId) {
    return jdbcClient.sql("""
            UPDATE quiz_room SET host_seen_at = clock_timestamp(), host_left = FALSE
            WHERE id = :id AND host_id = :hostId AND host_seen_at > clock_timestamp() - INTERVAL '3 minutes'
              AND (host_left OR host_seen_at < clock_timestamp() - INTERVAL '3 seconds')""")
        .param("id", id).param("hostId", hostId).update() > 0;
  }

  /** 나간 때부터 3분을 센다 */
  public void leaveHost(UUID id) {
    jdbcClient.sql("UPDATE quiz_room SET host_seen_at = clock_timestamp(), host_left = TRUE WHERE id = :id").param("id", id).update();
  }

  /** leadSeconds 뒤에 문제가 시작한다 */
  public void openQuestion(UUID id, int round, int number, int leadSeconds, int seconds) {
    jdbcClient.sql("""
            UPDATE quiz_round SET number = :number, starts_at = c.starts_at, ends_at = c.starts_at + CAST(:seconds AS int) * INTERVAL '1 second'
            FROM (SELECT clock_timestamp() + CAST(:lead AS int) * INTERVAL '1 second' AS starts_at) c WHERE room_id = :id AND round = :round""")
        .param("id", id).param("round", round).param("number", number).param("lead", leadSeconds).param("seconds", seconds).update();
    touchByHost(id);
  }

  public void closeQuestion(UUID id, int round) {
    jdbcClient.sql("UPDATE quiz_round SET ends_at = clock_timestamp() WHERE room_id = :id AND round = :round").param("id", id).param("round", round).update();
    touch(id);
  }

  public void finish(UUID id, int round, QuizFinishReason reason) {
    jdbcClient.sql("UPDATE quiz_round SET finished_at = clock_timestamp(), finish_reason = :reason WHERE room_id = :id AND round = :round")
        .param("id", id).param("round", round).param("reason", reason.name()).update();
    touchByHost(id);
  }

  public void close(UUID id, int round) {
    jdbcClient.sql("UPDATE quiz_round SET finish_reason = 'HOST_ENDED' WHERE room_id = :id AND round = :round").param("id", id).param("round", round).update();
    jdbcClient.sql("UPDATE quiz_room SET closed_at = clock_timestamp(), version = version + 1 WHERE id = :id").param("id", id).update();
  }

  /** 끝난 차례를 그대로 두고 남아 있는 사람과 함께 대기실부터 다시 한다. 방장을 기다리다 끝난 차례는 방장이 돌아와도 바뀌지 않게 끝난 때를 적는다 */
  public void startNextRound(RoomRow room) {
    jdbcClient.sql("""
            UPDATE quiz_round SET finished_at = r.host_seen_at + INTERVAL '3 minutes', finish_reason = 'HOST_LOST'
            FROM quiz_room r WHERE r.id = :id AND room_id = r.id AND round = :round AND finished_at IS NULL""")
        .param("id", room.id()).param("round", room.round()).update();
    jdbcClient.sql("INSERT INTO quiz_round (room_id, round) VALUES (:id, :next)").param("id", room.id()).param("next", room.round() + 1).update();
    jdbcClient.sql("""
            INSERT INTO quiz_player (room_id, round, member_id, name, joined_at)
            SELECT room_id, round + 1, member_id, name, joined_at FROM quiz_player WHERE room_id = :id AND round = :round AND left_at IS NULL""")
        .param("id", room.id()).param("round", room.round()).update();
    jdbcClient.sql("UPDATE quiz_room SET current_round = :next WHERE id = :id").param("id", room.id()).param("next", room.round() + 1).update();
    touchByHost(room.id());
  }

  /** 이미 냈으면 false다 */
  public boolean answer(UUID playerId, int number, String answer, boolean correct, long elapsedMillis) {
    return jdbcClient.sql("""
            INSERT INTO quiz_answer (player_id, number, answer, correct, elapsed_millis) VALUES (:playerId, :number, :answer, :correct, :elapsedMillis)
            ON CONFLICT DO NOTHING""")
        .param("playerId", playerId).param("number", number).param("answer", answer).param("correct", correct).param("elapsedMillis", elapsedMillis)
        .update() > 0;
  }

  /** 나간 사람은 기다리지 않는다 */
  public boolean isAllAnswered(UUID id, int round, int number) {
    return jdbcClient.sql("""
            SELECT NOT EXISTS (SELECT 1 FROM quiz_player p WHERE p.room_id = :id AND p.round = :round AND p.left_at IS NULL
              AND NOT EXISTS (SELECT 1 FROM quiz_answer a WHERE a.player_id = p.id AND a.number = :number))""")
        .param("id", id).param("round", round).param("number", number).query(Boolean.class).single();
  }

  public List<RankRow> findRanking(UUID id, int round) {
    return jdbcClient.sql("SELECT k.*, m.major, left(m.student_id, 2) AS admission FROM " + STATES + "CROSS JOIN LATERAL " + RANKS
            + "JOIN member m ON m.id = k.member_id WHERE t.id = :id AND t.round = :round ORDER BY k.rank, k.joined_at, k.id")
        .param("id", id).param("round", round).query(RankRow.class).list();
  }

  public List<AnswerCount> countAnswers(UUID id, int round) {
    return jdbcClient.sql("""
            SELECT a.number, a.answer, a.correct, count(*) AS count FROM quiz_player p JOIN quiz_answer a ON a.player_id = p.id
            WHERE p.room_id = :id AND p.round = :round GROUP BY a.number, a.answer, a.correct""")
        .param("id", id).param("round", round).query(AnswerCount.class).list();
  }

  public List<MyAnswer> findMyAnswers(UUID id, int round, UUID memberId) {
    return jdbcClient.sql("""
            SELECT a.number, a.answer, a.correct, a.elapsed_millis FROM quiz_player p JOIN quiz_answer a ON a.player_id = p.id
            WHERE p.room_id = :id AND p.round = :round AND p.member_id = :memberId""")
        .param("id", id).param("round", round).param("memberId", memberId).query(MyAnswer.class).list();
  }

  /** 내가 열었거나 푼 것을 나중에 끝난 것부터 준다 */
  public List<QuizResultSummaryResponse> findResults(UUID memberId, int limit) {
    return jdbcClient.sql("SELECT t.id AS room_id, t.round, t.name AS room_name, t.quiz_title, coalesce(t.host_id = :memberId, FALSE) AS host, t.finished_at, "
            + "t.finish_reason, t.completed_count, t.question_count, " + PLAYER_COUNT + " AS player_count, k.rank AS my_rank, k.correct_count AS my_correct_count FROM "
            + STATES + "LEFT JOIN LATERAL (SELECT * FROM " + RANKS + "WHERE k.member_id = :memberId) k ON TRUE WHERE " + FINISHED + """
             AND (t.host_id = :memberId OR EXISTS (SELECT 1 FROM quiz_player p WHERE p.room_id = t.id AND p.round = t.round AND p.member_id = :memberId))
            ORDER BY t.finished_at DESC LIMIT :limit""")
        .param("memberId", memberId).param("limit", limit).query(QuizResultSummaryResponse.class).list();
  }

  // 고칠 수 있는 이름과 문제라서, 처리가 끝난 뒤에 같은 학생이 다시 신고하면 처리 전으로 되돌린다
  public void report(UUID roomId, UUID quizId, UUID memberId, String reason, String detail) {
    jdbcClient.sql("INSERT INTO quiz_report (room_id, quiz_id, member_id, reason, detail) "
            + "VALUES (CAST(:roomId AS uuid), CAST(:quizId AS uuid), :memberId, :reason, :detail) ON CONFLICT (" + (quizId == null ? "room_id" : "quiz_id") + """
            , member_id) DO UPDATE
              SET reason = EXCLUDED.reason, detail = EXCLUDED.detail, created_at = now(), handled_at = NULL, handled_by = NULL
              WHERE quiz_report.handled_at IS NOT NULL""")
        .param("roomId", quizId == null ? roomId : null).param("quizId", quizId).param("memberId", memberId).param("reason", reason).param("detail", detail)
        .update();
  }

  /** 닫힌 지 오래된 방의 코드를 다른 방이 쓰게 한다. 방장이 이틀 동안 보지 않은 방은 모두 닫혀 있다 */
  public void releaseCodes() {
    jdbcClient.sql("UPDATE quiz_room SET code = NULL WHERE code IS NOT NULL AND host_seen_at < now() - INTERVAL '2 days'").update();
  }

  /** 한 번도 시작하지 않은 방은 하루, 신고됐으면 30일 뒤에 지운다. 푼 방은 지난 결과라서 지우지 않는다. 지운 방의 방장을 돌려준다 */
  public List<UUID> deleteOld() {
    return jdbcClient.sql("""
            DELETE FROM quiz_room r WHERE NOT EXISTS (SELECT 1 FROM quiz_round d WHERE d.room_id = r.id AND d.number > 0) AND r.host_seen_at < now() -
              CASE WHEN EXISTS (SELECT 1 FROM quiz_report t WHERE t.room_id = r.id) THEN INTERVAL '30 days' ELSE INTERVAL '1 day' END
            RETURNING r.host_id""")
        .query(UUID.class).list();
  }

  /** 방장이 한 일이라 방장이 보고 있다는 뜻이기도 하다 */
  private void touchByHost(UUID id) {
    jdbcClient.sql("UPDATE quiz_room SET version = version + 1, host_seen_at = clock_timestamp(), host_left = FALSE WHERE id = :id").param("id", id).update();
  }
}
