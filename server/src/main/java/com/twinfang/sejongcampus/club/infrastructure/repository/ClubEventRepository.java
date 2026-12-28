package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.application.dto.request.ClubEventRequest;
import com.twinfang.sejongcampus.club.core.ClubEventStatus;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.sql.Timestamp;
import java.sql.Types;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 행사와 함께하는 동아리, 참석 답 */
@Repository
@RequiredArgsConstructor
public class ClubEventRepository {

  private static final String JOINED = "status IN ('HOST', 'ACCEPTED')";
  // 끝나는 시간이 없으면 시작한 날이 지날 때까지 다가오는 행사다
  private static final String OVER =
      "COALESCE(e.ends_at, date_trunc('day', e.starts_at, 'Asia/Seoul') + interval '1 day') <= now()";
  private static final String FROM_CLUB = "FROM club_event e JOIN club_event_club l ON l.event_id = e.id AND l.club_id = :clubId ";
  private static final String SELECT = """
      SELECT e.id, e.name, e.place, e.starts_at, e.ends_at, e.description, e.answerable, e.answer_until, e.canceled_at IS NOT NULL AS canceled,
        %s AS over, l.status, l.reminded_on,
        (SELECT a.attending FROM club_event_answer a WHERE a.event_id = e.id AND a.member_id = CAST(:memberId AS uuid)) AS my_attending
      """.formatted(OVER) + FROM_CLUB;
  private static final String VISIBLE = " WHERE (l.%s OR (:manager AND l.status = 'PENDING')) ".formatted(JOINED);

  private final JdbcClient jdbcClient;

  /** 한 동아리에서 본 행사. status와 remindedOn은 그 동아리의 것이다 */
  public record EventRow(UUID id, String name, String place, Instant startsAt, Instant endsAt, String description, boolean answerable,
      Instant answerUntil, boolean canceled, boolean over, ClubEventStatus status, LocalDate remindedOn, Boolean myAttending) {

    public boolean isAnswerOpen() {
      return answerable && !canceled && Instant.now().isBefore(answerUntil == null ? startsAt : answerUntil);
    }
  }

  public record EventClubRow(UUID eventId, UUID clubId, String name, ClubEventStatus status, int attending) {
  }

  public record CountRow(UUID eventId, int total, int attending, int absent) {
  }

  /** 행사를 보는 한 사람. 여러 동아리에 속하면 한 곳만 적는다. attending은 답하지 않았으면 null이다 */
  public record AttendeeRow(UUID memberId, UUID clubId, String clubName, String studentId, String major, String name, Avatar avatar, String photoUrl,
      Boolean attending) {
  }

  /** clubId는 받을 사람의 동아리이고 hostName은 여는 동아리의 이름이다 */
  public record Reminder(UUID eventId, String name, String place, Instant startsAt, UUID clubId, String hostName, UUID memberId) {
  }

  public record PastForm(UUID id, String name, Instant startsAt) {
  }

  /** past가 거짓이면 다가오는 행사를 가까운 것부터, 참이면 지난 행사를 최근 것부터 준다. memberId는 관리자가 보면 null이다 */
  public List<EventRow> findAll(UUID clubId, UUID memberId, boolean manager, boolean past, int limit, long offset) {
    return jdbcClient.sql(SELECT + VISIBLE + "AND (" + OVER + ") = :past ORDER BY e.starts_at " + (past ? "DESC" : "ASC")
            + ", e.id LIMIT :limit OFFSET :offset")
        .param("clubId", clubId).param("memberId", memberId).param("manager", manager).param("past", past)
        .param("limit", limit).param("offset", offset)
        .query(EventRow.class).list();
  }

  public long count(UUID clubId, boolean manager, boolean past) {
    return jdbcClient.sql("SELECT count(*) " + FROM_CLUB + VISIBLE + "AND (" + OVER + ") = :past")
        .param("clubId", clubId).param("manager", manager).param("past", past)
        .query(Long.class).single();
  }

  public Optional<EventRow> find(UUID clubId, UUID id, UUID memberId, boolean manager) {
    return jdbcClient.sql(SELECT + VISIBLE + "AND e.id = :id")
        .param("clubId", clubId).param("memberId", memberId).param("manager", manager).param("id", id)
        .query(EventRow.class).optional();
  }

  /** 여러 동아리가 함께 쓰는 행사라 동아리를 잠근 뒤에 행사도 잠근다 */
  public void lock(UUID id) {
    jdbcClient.sql("SELECT id FROM club_event WHERE id = :id FOR NO KEY UPDATE").param("id", id).query(UUID.class).optional();
  }

  /** attending은 그 동아리에 속한 사람만 센다. 두 동아리에 속한 사람은 양쪽에 모두 센다 */
  public List<EventClubRow> findClubs(Collection<UUID> eventIds) {
    return jdbcClient.sql("""
            SELECT l.event_id, l.club_id, c.name, l.status, count(p.member_id) AS attending
            FROM club_event_club l JOIN club c ON c.id = l.club_id
            LEFT JOIN club_event_answer a ON a.event_id = l.event_id AND a.attending
            LEFT JOIN club_person p ON p.club_id = l.club_id AND p.member_id = a.member_id
            WHERE l.event_id IN (:eventIds)
            GROUP BY l.event_id, l.club_id, c.name, l.status ORDER BY l.status <> 'HOST', c.name""")
        .param("eventIds", eventIds)
        .query(EventClubRow.class).list();
  }

  public List<CountRow> findCounts(Collection<UUID> eventIds) {
    return jdbcClient.sql("""
            SELECT x.event_id, count(*) AS total, count(*) FILTER (WHERE a.attending) AS attending,
              count(*) FILTER (WHERE NOT a.attending) AS absent
            FROM (SELECT DISTINCT l.event_id, p.member_id FROM club_event_club l JOIN club_person p ON p.club_id = l.club_id
              WHERE l.event_id IN (:eventIds) AND l.%s) x
            LEFT JOIN club_event_answer a ON a.event_id = x.event_id AND a.member_id = x.member_id
            GROUP BY x.event_id""".formatted(JOINED))
        .param("eventIds", eventIds)
        .query(CountRow.class).list();
  }

  /** 함께하는 동아리의 모든 사람. 여러 동아리에 속하면 clubId의 동아리, 여는 동아리 순서로 한 곳만 적는다 */
  public List<AttendeeRow> findPeople(UUID id, UUID clubId) {
    return jdbcClient.sql("""
            SELECT DISTINCT ON (b.student_id) b.id AS member_id, l.club_id, c.name AS club_name, b.student_id, b.major, b.name, b.avatar, b.photo_url, a.attending
            FROM club_event_club l JOIN club c ON c.id = l.club_id JOIN club_person p ON p.club_id = l.club_id
            JOIN member b ON b.id = p.member_id LEFT JOIN club_event_answer a ON a.event_id = l.event_id AND a.member_id = b.id
            WHERE l.event_id = :id AND l.%s
            ORDER BY b.student_id, l.club_id <> :clubId, l.status <> 'HOST', l.club_id""".formatted(JOINED))
        .param("id", id).param("clubId", clubId)
        .query(AttendeeRow.class).list();
  }

  /** 이때 시작하는 행사를 알릴 사람. 답을 받는 행사는 참석하는 사람만이고, 한 사람은 행사마다 한 줄이다 */
  public List<Reminder> findReminders(Instant from, Instant until) {
    return jdbcClient.sql("""
            SELECT DISTINCT ON (e.id, p.member_id) e.id AS event_id, e.name, e.place, e.starts_at, l.club_id, c.name AS host_name, p.member_id
            FROM club_event e JOIN club_event_club h ON h.event_id = e.id AND h.status = 'HOST' JOIN club c ON c.id = h.club_id
            JOIN club_event_club l ON l.event_id = e.id
            JOIN club_person p ON p.club_id = l.club_id
            LEFT JOIN club_event_answer a ON a.event_id = e.id AND a.member_id = p.member_id
            WHERE e.starts_at >= :from AND e.starts_at < :until AND e.canceled_at IS NULL AND l.%s AND (NOT e.answerable OR a.attending)
            ORDER BY e.id, p.member_id, l.status <> 'HOST', l.club_id""".formatted(JOINED))
        .param("from", Timestamp.from(from)).param("until", Timestamp.from(until))
        .query(Reminder.class).list();
  }

  public UUID create(UUID clubId, ClubEventRequest request) {
    UUID id = bind(jdbcClient.sql("""
            INSERT INTO club_event (name, place, starts_at, ends_at, description, answerable, answer_until)
            VALUES (:name, :place, :startsAt, :endsAt, :description, :answerable, :answerUntil) RETURNING id"""), request)
        .query(UUID.class).single();
    jdbcClient.sql("INSERT INTO club_event_club (event_id, club_id, status) VALUES (:id, :clubId, 'HOST')")
        .param("id", id).param("clubId", clubId)
        .update();
    return id;
  }

  public void update(UUID id, ClubEventRequest request) {
    bind(jdbcClient.sql("""
            UPDATE club_event SET name = :name, place = :place, starts_at = :startsAt, ends_at = :endsAt, description = :description,
              answerable = :answerable, answer_until = :answerUntil WHERE id = :id"""), request)
        .param("id", id)
        .update();
  }

  public void cancel(UUID id) {
    jdbcClient.sql("UPDATE club_event SET canceled_at = now() WHERE id = :id").param("id", id).update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("DELETE FROM club_event WHERE id = :id").param("id", id).update();
  }

  /** 새로 초대했거나 거절한 동아리를 다시 초대했으면 참이다 */
  public boolean invite(UUID id, UUID clubId) {
    return jdbcClient.sql("""
            INSERT INTO club_event_club (event_id, club_id, status) VALUES (:id, :clubId, 'PENDING')
            ON CONFLICT (event_id, club_id) DO UPDATE SET status = 'PENDING' WHERE club_event_club.status = 'DECLINED'""")
        .param("id", id).param("clubId", clubId)
        .update() > 0;
  }

  public void changeStatus(UUID id, UUID clubId, ClubEventStatus status) {
    jdbcClient.sql("UPDATE club_event_club SET status = :status WHERE event_id = :id AND club_id = :clubId")
        .param("status", status.name()).param("id", id).param("clubId", clubId)
        .update();
  }

  /** 여는 동아리는 뺄 수 없다. 초대하지 않은 동아리면 false다 */
  public boolean removeClub(UUID id, UUID clubId) {
    return jdbcClient.sql("DELETE FROM club_event_club WHERE event_id = :id AND club_id = :clubId AND status <> 'HOST'")
        .param("id", id).param("clubId", clubId)
        .update() > 0;
  }

  public void answer(UUID id, UUID memberId, boolean attending) {
    jdbcClient.sql("""
            INSERT INTO club_event_answer (event_id, member_id, attending) VALUES (:id, :memberId, :attending)
            ON CONFLICT (event_id, member_id) DO UPDATE SET attending = EXCLUDED.attending""")
        .param("id", id).param("memberId", memberId).param("attending", attending)
        .update();
  }

  public void deleteAnswer(UUID id, UUID memberId) {
    jdbcClient.sql("DELETE FROM club_event_answer WHERE event_id = :id AND member_id = :memberId")
        .param("id", id).param("memberId", memberId)
        .update();
  }

  public boolean hasAttending(UUID id) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM club_event_answer WHERE event_id = :id AND attending)")
        .param("id", id)
        .query(Boolean.class).single();
  }

  /** 우리 동아리가 열었고 신청서에 질문이 있는 행사를 최근 것부터 준다 */
  public List<PastForm> findPastForms(UUID clubId, int limit) {
    return jdbcClient.sql("""
            SELECT e.id, e.name, e.starts_at FROM club_event_form f JOIN club_event e ON e.id = f.event_id
            JOIN club_event_club l ON l.event_id = e.id AND l.club_id = :clubId AND l.status = 'HOST'
            WHERE jsonb_array_length(f.questions) > 0 ORDER BY e.starts_at DESC, e.id LIMIT :limit""")
        .param("clubId", clubId).param("limit", limit)
        .query(PastForm.class).list();
  }

  public void markReminded(UUID id, UUID clubId, LocalDate today) {
    jdbcClient.sql("UPDATE club_event_club SET reminded_on = :today WHERE event_id = :id AND club_id = :clubId")
        .param("today", today).param("id", id).param("clubId", clubId)
        .update();
  }

  /** 함께하는 어느 동아리에도 속하지 않게 된 학생의 답을 지운다 */
  public void deleteOutsiderAnswers(UUID memberId) {
    deleteOutsiders("a.member_id = :id", memberId);
  }

  /** 동아리가 행사에서 빠진 뒤, 남은 동아리에 속하지 않은 사람의 답을 지운다 */
  public void deleteLeftAnswers(UUID id) {
    deleteOutsiders("a.event_id = :id", id);
  }

  // 신청서로 받는 행사는 운영진이 나중에도 보므로 남긴다
  private void deleteOutsiders(String where, UUID id) {
    jdbcClient.sql("""
            DELETE FROM club_event_answer a WHERE %s AND NOT EXISTS (
              SELECT 1 FROM club_event_club l JOIN club_person p ON p.club_id = l.club_id
              WHERE l.event_id = a.event_id AND p.member_id = a.member_id AND l.%s)
              AND NOT EXISTS (SELECT 1 FROM club_event_form f WHERE f.event_id = a.event_id)""".formatted(where, JOINED))
        .param("id", id)
        .update();
  }

  private JdbcClient.StatementSpec bind(JdbcClient.StatementSpec statement, ClubEventRequest request) {
    return statement
        .param("name", request.name()).param("place", request.place(), Types.VARCHAR)
        .param("startsAt", Timestamp.from(request.startsAt())).param("endsAt", toTimestamp(request.endsAt()), Types.TIMESTAMP)
        .param("description", request.description(), Types.VARCHAR).param("answerable", request.answerable())
        .param("answerUntil", toTimestamp(request.answerUntil()), Types.TIMESTAMP);
  }

  private Timestamp toTimestamp(Instant instant) {
    return instant == null ? null : Timestamp.from(instant);
  }
}
