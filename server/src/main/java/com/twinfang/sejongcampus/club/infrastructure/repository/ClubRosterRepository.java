package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.core.ClubGrade;
import java.sql.Types;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 부원 명부. 부원과 운영진을 합쳐 한 사람이 한 줄이다 */
@Repository
@RequiredArgsConstructor
public class ClubRosterRepository {

  private static final String SELECT = """
      SELECT COALESCE(m.id, g.id) AS id, b.id AS member_id, b.student_id, b.name, b.major, b.enrollment_status, g.grade,
        e.track, e.department, e.confirmed_at, e.correction, e.phone
      FROM (SELECT member_id FROM club_member WHERE club_id = :clubId
            UNION SELECT member_id FROM club_manager WHERE club_id = :clubId) p
      JOIN member b ON b.id = p.member_id
      LEFT JOIN club_member m ON m.club_id = :clubId AND m.member_id = b.id
      LEFT JOIN club_manager g ON g.club_id = :clubId AND g.member_id = b.id
      LEFT JOIN club_roster_entry e ON e.club_id = :clubId AND e.member_id = b.id
      """;

  private final JdbcClient jdbcClient;

  /** 재학 상태는 확인하지 않은 줄에도 있다. 본인이 아닌 사람에게 줄 때는 ClubRosterResponse로 바꿔 가린다 */
  public record RosterRow(UUID id, UUID memberId, String studentId, String name, String major, String enrollmentStatus, ClubGrade grade,
      String track, String department, Instant confirmedAt, String correction, String phone) {
  }

  public List<RosterRow> findAll(UUID clubId) {
    return jdbcClient.sql(SELECT + "ORDER BY b.student_id").param("clubId", clubId).query(RosterRow.class).list();
  }

  public Optional<RosterRow> find(UUID clubId, UUID memberId) {
    return jdbcClient.sql(SELECT + "WHERE b.id = :memberId").param("clubId", clubId).param("memberId", memberId)
        .query(RosterRow.class).optional();
  }

  /** 다른 동아리 명부에 가장 나중에 적은 번호 */
  public Optional<String> findOtherPhone(UUID clubId, UUID memberId) {
    return jdbcClient.sql("""
            SELECT phone FROM club_roster_entry WHERE member_id = :memberId AND club_id <> :clubId AND phone IS NOT NULL
            ORDER BY confirmed_at DESC NULLS LAST LIMIT 1""")
        .param("clubId", clubId).param("memberId", memberId)
        .query(String.class).optional();
  }

  public void confirm(UUID clubId, UUID memberId, String phone) {
    jdbcClient.sql("""
            INSERT INTO club_roster_entry (club_id, member_id, confirmed_at, phone) VALUES (:clubId, :memberId, now(), :phone)
            ON CONFLICT (club_id, member_id) DO UPDATE SET confirmed_at = now(), correction = NULL, phone = EXCLUDED.phone""")
        .param("clubId", clubId).param("memberId", memberId).param("phone", phone)
        .update();
  }

  /** 본인이 확인했는지는 그대로 둔다 */
  public void changePhone(UUID clubId, UUID memberId, String phone) {
    jdbcClient.sql("""
            INSERT INTO club_roster_entry (club_id, member_id, phone) VALUES (:clubId, :memberId, :phone)
            ON CONFLICT (club_id, member_id) DO UPDATE SET phone = EXCLUDED.phone""")
        .param("clubId", clubId).param("memberId", memberId).param("phone", phone, Types.VARCHAR)
        .update();
  }

  public void requestCorrection(UUID clubId, UUID memberId, String correction) {
    jdbcClient.sql("""
            INSERT INTO club_roster_entry (club_id, member_id, correction) VALUES (:clubId, :memberId, :correction)
            ON CONFLICT (club_id, member_id) DO UPDATE SET confirmed_at = NULL, correction = EXCLUDED.correction""")
        .param("clubId", clubId).param("memberId", memberId).param("correction", correction)
        .update();
  }

  public void edit(UUID clubId, UUID memberId, String track, String department) {
    jdbcClient.sql("""
            INSERT INTO club_roster_entry (club_id, member_id, track, department) VALUES (:clubId, :memberId, :track, :department)
            ON CONFLICT (club_id, member_id)
            DO UPDATE SET track = EXCLUDED.track, department = EXCLUDED.department, confirmed_at = NULL""")
        .param("clubId", clubId).param("memberId", memberId).param("track", track)
        .param("department", department, Types.VARCHAR)
        .update();
  }

  public void reset(UUID clubId, UUID memberId) {
    jdbcClient.sql("""
            UPDATE club_roster_entry SET track = NULL, department = NULL, confirmed_at = NULL
            WHERE club_id = :clubId AND member_id = :memberId AND track IS NOT NULL""")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }

  public void resolveCorrection(UUID clubId, UUID memberId) {
    jdbcClient.sql("""
            UPDATE club_roster_entry SET correction = NULL, confirmed_at = NULL
            WHERE club_id = :clubId AND member_id = :memberId AND correction IS NOT NULL""")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }

  /** 부원도 운영진도 아니면 확인과 고친 값을 지운다. 다시 들어오면 새로 확인한다 */
  public void deleteOutsider(UUID clubId, UUID memberId) {
    jdbcClient.sql("""
            DELETE FROM club_roster_entry WHERE club_id = :clubId AND member_id = :memberId
              AND NOT EXISTS (SELECT 1 FROM club_member WHERE club_id = :clubId AND member_id = :memberId)
              AND NOT EXISTS (SELECT 1 FROM club_manager WHERE club_id = :clubId AND member_id = :memberId)""")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }

  public Optional<LocalDate> findAskedOn(UUID clubId) {
    return jdbcClient.sql("SELECT roster_asked_on FROM club WHERE id = :clubId AND roster_asked_on IS NOT NULL")
        .param("clubId", clubId)
        .query(LocalDate.class).optional();
  }

  /** 오늘 이미 부탁했으면 false다 */
  public boolean markAsked(UUID clubId, LocalDate today) {
    return jdbcClient.sql("UPDATE club SET roster_asked_on = :today WHERE id = :clubId AND roster_asked_on IS DISTINCT FROM :today")
        .param("clubId", clubId).param("today", today)
        .update() > 0;
  }
}
