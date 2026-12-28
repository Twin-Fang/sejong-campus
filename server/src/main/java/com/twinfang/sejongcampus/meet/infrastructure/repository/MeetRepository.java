package com.twinfang.sejongcampus.meet.infrastructure.repository;

import com.twinfang.sejongcampus.meet.application.dto.response.MeetsResponse.MeetSummary;
import com.twinfang.sejongcampus.meet.core.MeetTable;
import com.twinfang.sejongcampus.meet.core.MeetTime;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.sql.Date;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class MeetRepository {

  private static final String SELECT = "SELECT t.*, c.name AS creator_name FROM meet t JOIN member c ON c.id = t.creator_id ";

  private final JdbcClient jdbcClient;

  /** confirmed는 정하기 전이면 null이다 */
  public record Meet(UUID id, String name, UUID creatorId, String creatorName, MeetTable table, String inviteCode, MeetTime confirmed) {
  }

  public record Participant(UUID memberId, String name, Avatar avatar, String photoUrl, boolean responded, List<LocalDateTime> slots) {
  }

  public record Membership(UUID memberId, boolean left) {
  }

  public record ConfirmedMeet(UUID id, String name, MeetTime time) {
  }

  public UUID create(String name, UUID creatorId, MeetTable table, String inviteCode) {
    return jdbcClient.sql("""
            INSERT INTO meet (name, creator_id, dates, start_minute, end_minute, invite_code)
            VALUES (:name, :creatorId, string_to_array(:dates, ',')::date[], :start, :end, :inviteCode) RETURNING id""")
        .param("name", name).param("creatorId", creatorId).param("dates", join(table.dates()))
        .param("start", table.startMinute()).param("end", table.endMinute()).param("inviteCode", inviteCode)
        .query(UUID.class).single();
  }

  public Optional<Meet> find(UUID id) {
    return jdbcClient.sql(SELECT + "WHERE t.id = :id").param("id", id).query((rs, row) -> toMeet(rs)).optional();
  }

  public Optional<Meet> findByCode(String inviteCode) {
    return jdbcClient.sql(SELECT + "WHERE t.invite_code = :inviteCode").param("inviteCode", inviteCode).query((rs, row) -> toMeet(rs)).optional();
  }

  /** 방을 고치거나 사람이 드나드는 동안 다른 일을 기다리게 한다 */
  public Optional<Meet> lock(UUID id) {
    return jdbcClient.sql(SELECT + "WHERE t.id = :id FOR NO KEY UPDATE OF t").param("id", id).query((rs, row) -> toMeet(rs)).optional();
  }

  /** 시간을 저장하는 학생끼리는 기다리지 않고, 만든 사람이 방을 고치거나 시간을 정하는 일만 기다리게 한다 */
  public Optional<Meet> lockShared(UUID id) {
    return jdbcClient.sql(SELECT + "WHERE t.id = :id FOR SHARE OF t").param("id", id).query((rs, row) -> toMeet(rs)).optional();
  }

  /** 표에서 빠진 칸은 고른 시간에서도 버린다 */
  public void update(UUID id, String name, MeetTable table) {
    jdbcClient.sql("""
            UPDATE meet SET name = :name, dates = string_to_array(:dates, ',')::date[], start_minute = :start, end_minute = :end
            WHERE id = :id""")
        .param("name", name).param("dates", join(table.dates()))
        .param("start", table.startMinute()).param("end", table.endMinute()).param("id", id)
        .update();
    jdbcClient.sql("""
            UPDATE meet_participant SET slots = ARRAY(
              SELECT s FROM unnest(slots) s WHERE s = ANY (string_to_array(:slots, ',')::timestamp[]) ORDER BY s)
            WHERE meet_id = :id""")
        .param("slots", join(table.slots())).param("id", id)
        .update();
  }

  /** time이 null이면 정하기 전으로 돌아간다 */
  public void confirm(UUID id, MeetTime time) {
    jdbcClient.sql("""
            UPDATE meet SET confirmed_date = CAST(:date AS date), confirmed_start_minute = CAST(:start AS int),
              confirmed_end_minute = CAST(:end AS int) WHERE id = :id""")
        .param("date", time == null ? null : time.date())
        .param("start", time == null ? null : MeetTime.toMinute(time.startTime()))
        .param("end", time == null ? null : MeetTime.toMinute(time.endTime()))
        .param("id", id)
        .update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("DELETE FROM meet WHERE id = :id").param("id", id).update();
  }

  /** 새로 들어왔거나 나갔다가 다시 들어왔으면 참이다 */
  public boolean join(UUID id, UUID memberId) {
    return jdbcClient.sql("""
            INSERT INTO meet_participant (meet_id, member_id) VALUES (:id, :memberId)
            ON CONFLICT (meet_id, member_id) DO UPDATE SET left_at = NULL, joined_at = now() WHERE meet_participant.left_at IS NOT NULL""")
        .param("id", id).param("memberId", memberId)
        .update() > 0;
  }

  public void leave(UUID id, UUID memberId) {
    jdbcClient.sql("""
            UPDATE meet_participant SET left_at = now(), slots = '{}', responded = FALSE
            WHERE meet_id = :id AND member_id = :memberId""")
        .param("id", id).param("memberId", memberId)
        .update();
  }

  public void saveSlots(UUID id, UUID memberId, Collection<LocalDateTime> slots) {
    jdbcClient.sql("""
            UPDATE meet_participant SET slots = string_to_array(:slots, ',')::timestamp[], responded = TRUE
            WHERE meet_id = :id AND member_id = :memberId AND left_at IS NULL""")
        .param("slots", join(slots)).param("id", id).param("memberId", memberId)
        .update();
  }

  public boolean isParticipant(UUID id, UUID memberId) {
    return jdbcClient.sql("""
            SELECT EXISTS (SELECT 1 FROM meet_participant WHERE meet_id = :id AND member_id = :memberId AND left_at IS NULL)""")
        .param("id", id).param("memberId", memberId)
        .query(Boolean.class).single();
  }

  public List<Membership> findMemberships(UUID id) {
    return jdbcClient.sql("SELECT member_id, left_at IS NOT NULL AS \"left\" FROM meet_participant WHERE meet_id = :id")
        .param("id", id)
        .query(Membership.class).list();
  }

  /** 만든 사람이 맨 앞이고, 그다음은 들어온 순서다 */
  public List<Participant> findParticipants(UUID id) {
    return jdbcClient.sql("""
            SELECT p.member_id, m.name, m.avatar, m.photo_url, p.responded, p.slots
            FROM meet_participant p JOIN member m ON m.id = p.member_id JOIN meet t ON t.id = p.meet_id
            WHERE p.meet_id = :id AND p.left_at IS NULL
            ORDER BY p.member_id <> t.creator_id, p.joined_at, p.member_id""")
        .param("id", id)
        .query((rs, row) -> new Participant(rs.getObject("member_id", UUID.class), rs.getString("name"),
            Avatar.valueOf(rs.getString("avatar")), rs.getString("photo_url"), rs.getBoolean("responded"),
            Arrays.stream((Timestamp[]) rs.getArray("slots").getArray()).map(Timestamp::toLocalDateTime).toList()))
        .list();
  }

  /** created가 참이면 내가 만든 방, 거짓이면 참여한 방이다 */
  public List<MeetSummary> findAll(UUID memberId, boolean created) {
    return jdbcClient.sql("""
            SELECT t.*, c.name AS creator_name, me.responded, n.participants, n.respondents
            FROM meet_participant me JOIN meet t ON t.id = me.meet_id JOIN member c ON c.id = t.creator_id
            CROSS JOIN LATERAL (SELECT count(*) AS participants, count(*) FILTER (WHERE p.responded) AS respondents
              FROM meet_participant p WHERE p.meet_id = t.id AND p.left_at IS NULL) n
            WHERE me.member_id = :memberId AND me.left_at IS NULL AND (t.creator_id = :memberId) = :created
            ORDER BY t.created_at DESC, t.id""")
        .param("memberId", memberId).param("created", created)
        .query((rs, row) -> {
          Meet meet = toMeet(rs);
          return new MeetSummary(meet.id(), meet.name(), meet.creatorName(), meet.table().dates(), rs.getInt("participants"),
              rs.getInt("respondents"), rs.getBoolean("responded"), meet.confirmed());
        })
        .list();
  }

  /** 두 날을 모두 포함한다 */
  public List<ConfirmedMeet> findConfirmed(UUID memberId, LocalDate from, LocalDate to) {
    return jdbcClient.sql(SELECT + """
            JOIN meet_participant p ON p.meet_id = t.id AND p.member_id = :memberId AND p.left_at IS NULL
            WHERE t.confirmed_date BETWEEN :from AND :to ORDER BY t.confirmed_date, t.confirmed_start_minute, t.id""")
        .param("memberId", memberId).param("from", from).param("to", to)
        .query((rs, row) -> toMeet(rs)).list().stream()
        .map(meet -> new ConfirmedMeet(meet.id(), meet.name(), meet.confirmed()))
        .toList();
  }

  private Meet toMeet(ResultSet rs) throws SQLException {
    List<LocalDate> dates = Arrays.stream((Date[]) rs.getArray("dates").getArray()).map(Date::toLocalDate).toList();
    LocalDate confirmedDate = rs.getObject("confirmed_date", LocalDate.class);
    return new Meet(rs.getObject("id", UUID.class), rs.getString("name"), rs.getObject("creator_id", UUID.class), rs.getString("creator_name"),
        new MeetTable(dates, rs.getInt("start_minute"), rs.getInt("end_minute")), rs.getString("invite_code"),
        confirmedDate == null ? null
            : MeetTime.of(confirmedDate, rs.getInt("confirmed_start_minute"), rs.getInt("confirmed_end_minute")));
  }

  private String join(Collection<?> values) {
    return values.stream().map(Object::toString).collect(Collectors.joining(","));
  }
}
