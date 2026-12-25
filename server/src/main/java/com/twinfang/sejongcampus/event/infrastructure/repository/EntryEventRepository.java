package com.twinfang.sejongcampus.event.infrastructure.repository;

import com.twinfang.sejongcampus.event.core.EntryEvent;
import com.twinfang.sejongcampus.event.core.EventHostType;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.sql.Types;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 신청을 받는 행사와 알림 받기 */
@Repository
@RequiredArgsConstructor
public class EntryEventRepository {

  private static final String FROM = " FROM entry_event e LEFT JOIN club c ON c.id = e.club_id LEFT JOIN entry_group g ON g.id = e.group_id ";
  private static final String SELECT = """
      SELECT e.*, COALESCE(c.name, g.name) AS host_name,
        COALESCE((SELECT max(n.number) FROM entry n WHERE n.event_id = e.id), 0) AS last_number
      """ + FROM;
  private static final String HOSTED = " (e.club_id = ANY(CAST(:clubIds AS uuid[])) OR e.group_id = ANY(CAST(:groupIds AS uuid[]))) ";

  private final JdbcClient jdbcClient;

  /** 올리거나 고칠 값 */
  public record EventValues(String name, String description, String place, Instant receiveStartsAt, Instant receiveEndsAt, int capacity,
      String method, Instant opensAt, Instant closesAt, Integer lateMinutes, boolean leaveAllowed, List<String> departments) {
  }

  public Optional<EntryEvent> find(UUID id) {
    return jdbcClient.sql(SELECT + "WHERE e.id = :id").param("id", id).query(this::toEvent).optional();
  }

  /** 취소한 것도 함께, since 뒤에 신청을 마감하는 행사 */
  public List<EntryEvent> findClosingAfter(Instant since) {
    return jdbcClient.sql(SELECT + "WHERE e.closes_at > :since").param("since", Timestamp.from(since)).query(this::toEvent).list();
  }

  /** 같은 행사의 신청을 쓰고, 정하고, 넘기는 일이 겹치지 않게 한다 */
  public Optional<EntryEvent> lock(UUID id) {
    jdbcClient.sql("SELECT id FROM entry_event WHERE id = :id FOR NO KEY UPDATE").param("id", id).query(UUID.class).optional();
    return find(id);
  }

  /** 지금이나 앞으로 신청할 수 있는 행사를 여는 순서로 준다 */
  public List<EntryEvent> findOpen() {
    return jdbcClient.sql(SELECT + "WHERE e.canceled_at IS NULL AND e.closes_at > now() ORDER BY e.opens_at, e.id").query(this::toEvent).list();
  }

  /** 내가 신청했고 아직 끝나지 않은 행사 */
  public List<EntryEvent> findMine(UUID memberId) {
    return jdbcClient.sql(SELECT + """
            WHERE e.receive_ends_at > now() AND EXISTS (SELECT 1 FROM entry n WHERE n.event_id = e.id AND n.member_id = :memberId)
            ORDER BY e.receive_starts_at, e.id""")
        .param("memberId", memberId)
        .query(this::toEvent).list();
  }

  public Page<EntryEvent> findPast(Pageable pageable) {
    return findPage("WHERE e.receive_ends_at <= now()", List.of(), List.of(), pageable);
  }

  public Page<EntryEvent> findHosted(Collection<UUID> clubIds, Collection<UUID> groupIds, Pageable pageable) {
    return findPage("WHERE" + HOSTED, clubIds, groupIds, pageable);
  }

  public Page<EntryEvent> findAll(Pageable pageable) {
    return findPage("", List.of(), List.of(), pageable);
  }

  public UUID create(EventHostType hostType, UUID hostId, EventValues values) {
    return bind(jdbcClient.sql("""
            INSERT INTO entry_event (club_id, group_id, name, description, place, receive_starts_at, receive_ends_at, capacity, method,
              opens_at, closes_at, late_minutes, leave_allowed, departments)
            VALUES (:clubId, :groupId, :name, :description, :place, :receiveStartsAt, :receiveEndsAt, :capacity, :method,
              :opensAt, :closesAt, :lateMinutes, :leaveAllowed, :departments) RETURNING id"""), values)
        .param("clubId", hostType == EventHostType.CLUB ? hostId : null, Types.OTHER)
        .param("groupId", hostType == EventHostType.GROUP ? hostId : null, Types.OTHER)
        .query(UUID.class).single();
  }

  /** 여는 시각이 바뀌었을 수 있어, 아직 열리지 않았으면 여는 알림을 다시 보낼 수 있게 한다 */
  public void update(UUID id, EventValues values) {
    bind(jdbcClient.sql("""
            UPDATE entry_event SET name = :name, description = :description, place = :place, receive_starts_at = :receiveStartsAt,
              receive_ends_at = :receiveEndsAt, capacity = :capacity, method = :method, closes_at = :closesAt, late_minutes = :lateMinutes,
              leave_allowed = :leaveAllowed, departments = :departments,
              alarmed_at = CASE WHEN opens_at = :opensAt THEN alarmed_at END, opens_at = :opensAt
            WHERE id = :id"""), values)
        .param("id", id)
        .update();
  }

  public void cancel(UUID id) {
    jdbcClient.sql("UPDATE entry_event SET canceled_at = now() WHERE id = :id").param("id", id).update();
  }

  public void markDecided(UUID id, int applicantCount) {
    jdbcClient.sql("UPDATE entry_event SET decided_at = now(), applicant_count = :applicantCount WHERE id = :id")
        .param("id", id).param("applicantCount", applicantCount)
        .update();
  }

  /** 여는 알림을 보낼 차례를 잡는다. 서버 두 대가 함께 켜져 있어도 하나만 참이다 */
  public boolean markAlarmed(UUID id) {
    return jdbcClient.sql("UPDATE entry_event SET alarmed_at = now() WHERE id = :id AND alarmed_at IS NULL AND canceled_at IS NULL")
        .param("id", id)
        .update() > 0;
  }

  public void addAlarm(UUID id, UUID memberId) {
    jdbcClient.sql("INSERT INTO entry_event_alarm (event_id, member_id) VALUES (:id, :memberId) ON CONFLICT DO NOTHING")
        .param("id", id).param("memberId", memberId)
        .update();
  }

  public void removeAlarm(UUID id, UUID memberId) {
    jdbcClient.sql("DELETE FROM entry_event_alarm WHERE event_id = :id AND member_id = :memberId")
        .param("id", id).param("memberId", memberId)
        .update();
  }

  public boolean hasAlarm(UUID id, UUID memberId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM entry_event_alarm WHERE event_id = :id AND member_id = :memberId)")
        .param("id", id).param("memberId", memberId)
        .query(Boolean.class).single();
  }

  public List<UUID> findAlarmReceivers(UUID id) {
    return jdbcClient.sql("SELECT member_id FROM entry_event_alarm WHERE event_id = :id").param("id", id).query(UUID.class).list();
  }

  /** 신청이 끝난 행사에서 알림을 받겠다고 한 기록을 지운다 */
  public void deleteOldAlarms() {
    jdbcClient.sql("DELETE FROM entry_event_alarm a USING entry_event e WHERE e.id = a.event_id AND e.closes_at <= now()").update();
  }

  private Page<EntryEvent> findPage(String where, Collection<UUID> clubIds, Collection<UUID> groupIds, Pageable pageable) {
    String[] clubs = clubIds.stream().map(UUID::toString).toArray(String[]::new);
    String[] groups = groupIds.stream().map(UUID::toString).toArray(String[]::new);
    List<EntryEvent> found = jdbcClient.sql(SELECT + where + " ORDER BY e.receive_starts_at DESC, e.id LIMIT :size OFFSET :offset")
        .param("clubIds", clubs).param("groupIds", groups)
        .param("size", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query(this::toEvent).list();
    long total = jdbcClient.sql("SELECT count(*) FROM entry_event e " + where).param("clubIds", clubs).param("groupIds", groups)
        .query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }

  private JdbcClient.StatementSpec bind(JdbcClient.StatementSpec statement, EventValues values) {
    return statement
        .param("name", values.name()).param("description", values.description(), Types.VARCHAR).param("place", values.place())
        .param("receiveStartsAt", Timestamp.from(values.receiveStartsAt())).param("receiveEndsAt", Timestamp.from(values.receiveEndsAt()))
        .param("capacity", values.capacity()).param("method", values.method())
        .param("opensAt", Timestamp.from(values.opensAt())).param("closesAt", Timestamp.from(values.closesAt()))
        .param("lateMinutes", values.lateMinutes(), Types.INTEGER).param("leaveAllowed", values.leaveAllowed())
        .param("departments", values.departments().toArray(String[]::new));
  }

  private EntryEvent toEvent(ResultSet row, int index) throws SQLException {
    UUID clubId = row.getObject("club_id", UUID.class);
    return new EntryEvent(row.getObject("id", UUID.class), clubId == null ? EventHostType.GROUP : EventHostType.CLUB,
        clubId == null ? row.getObject("group_id", UUID.class) : clubId, row.getString("host_name"), row.getString("name"),
        row.getString("description"), row.getString("place"), instant(row, "receive_starts_at"), instant(row, "receive_ends_at"),
        row.getInt("capacity"), row.getString("method"), instant(row, "opens_at"), instant(row, "closes_at"),
        row.getObject("late_minutes", Integer.class), row.getBoolean("leave_allowed"),
        List.of((String[]) row.getArray("departments").getArray()), row.getObject("applicant_count", Integer.class),
        instant(row, "decided_at"), instant(row, "alarmed_at"), instant(row, "canceled_at"), row.getInt("last_number"));
  }

  private Instant instant(ResultSet row, String column) throws SQLException {
    Timestamp value = row.getTimestamp(column);
    return value == null ? null : value.toInstant();
  }
}
