package com.twinfang.sejongcampus.club.infrastructure.repository;

import static com.twinfang.sejongcampus.club.infrastructure.repository.ClubLeaderRepository.CLUBS;
import static com.twinfang.sejongcampus.club.infrastructure.repository.ClubLeaderRepository.POSITIONS;
import static com.twinfang.sejongcampus.club.infrastructure.repository.ClubLeaderRepository.REACHED;

import com.twinfang.sejongcampus.club.application.dto.request.ClubGuideRequest;
import com.twinfang.sejongcampus.club.application.dto.response.AdminClubGuideResponse;
import com.twinfang.sejongcampus.club.application.dto.response.ClubGuideResponse;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 세종캠퍼스가 회장단에게 보낸 안내와 읽음 */
@Repository
@RequiredArgsConstructor
public class ClubGuideRepository {

  private static final String SELECT = """
      SELECT t.id, t.title, t.content, t.president_only, t.sent_by, t.reminded_on, t.created_at, %s,
        (SELECT count(DISTINCT l.member_id) FROM club_leader l WHERE %s) AS total,
        (SELECT count(DISTINCT l.member_id) FROM club_leader l JOIN club_guide_read r ON r.member_id = l.member_id AND r.guide_id = t.id WHERE %s) AS read_count
      FROM club_guide t
      """.formatted(CLUBS, REACHED, REACHED);
  private static final String FROM_MINE = "FROM club_guide t JOIN club_leader l ON l.club_id = :clubId AND l.member_id = :memberId AND " + REACHED;
  private static final String SELECT_MINE = """
      SELECT t.id, t.title, t.content, t.created_at,
        EXISTS (SELECT 1 FROM club_guide_read r WHERE r.guide_id = t.id AND r.member_id = l.member_id) AS read
      """ + FROM_MINE;

  private final JdbcClient jdbcClient;

  /** 안내를 볼 수 있는 회장단 한 사람. clubId는 안내를 열 동아리이고, positions는 맡은 동아리와 권한이다 */
  public record Leader(UUID memberId, String studentId, String major, String name, UUID clubId, String positions, boolean done) {
  }

  public UUID create(ClubGuideRequest request, String adminName) {
    return jdbcClient.sql("""
            INSERT INTO club_guide (title, content, president_only, club_ids, sent_by)
            VALUES (:title, :content, :presidentOnly, CAST(:clubIds AS uuid[]), :sentBy) RETURNING id""")
        .param("title", request.title()).param("content", request.content())
        .param("presidentOnly", request.audience().presidentOnly())
        .param("clubIds", ClubLeaderRepository.toArray(request.audience().clubIds())).param("sentBy", adminName)
        .query(UUID.class).single();
  }

  public List<AdminClubGuideResponse> findAll(int limit, long offset) {
    return jdbcClient.sql(SELECT + "ORDER BY t.created_at DESC, t.id LIMIT :limit OFFSET :offset")
        .param("limit", limit).param("offset", offset)
        .query((rs, row) -> toGuide(rs)).list();
  }

  public Optional<AdminClubGuideResponse> find(UUID id) {
    return jdbcClient.sql(SELECT + "WHERE t.id = :id").param("id", id).query((rs, row) -> toGuide(rs)).optional();
  }

  public long count() {
    return jdbcClient.sql("SELECT count(*) FROM club_guide").query(Long.class).single();
  }

  /** 하루 한 번만 다시 알리게 잠근다 */
  public void lock(UUID id) {
    jdbcClient.sql("SELECT id FROM club_guide WHERE id = :id FOR UPDATE").param("id", id).query(UUID.class).optional();
  }

  public void markReminded(UUID id, LocalDate today) {
    jdbcClient.sql("UPDATE club_guide SET reminded_on = :today WHERE id = :id").param("today", today).param("id", id).update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("DELETE FROM club_guide WHERE id = :id").param("id", id).update();
  }

  public List<Leader> findLeaders(UUID id) {
    return jdbcClient.sql("""
            SELECT b.id AS member_id, b.student_id, b.major, b.name, (array_agg(l.club_id ORDER BY c.name))[1] AS club_id, %s AS positions,
              EXISTS (SELECT 1 FROM club_guide_read r WHERE r.guide_id = :id AND r.member_id = b.id) AS done
            FROM club_guide t JOIN club_leader l ON %s JOIN club c ON c.id = l.club_id JOIN member b ON b.id = l.member_id
            WHERE t.id = :id GROUP BY b.id ORDER BY b.student_id""".formatted(POSITIONS, REACHED))
        .param("id", id)
        .query(Leader.class).list();
  }

  /** 이 동아리의 회장단인 회원이 보는 안내 */
  public List<ClubGuideResponse> findMine(UUID clubId, UUID memberId, int limit, long offset) {
    return jdbcClient.sql(SELECT_MINE + " ORDER BY t.created_at DESC, t.id LIMIT :limit OFFSET :offset")
        .param("clubId", clubId).param("memberId", memberId).param("limit", limit).param("offset", offset)
        .query(ClubGuideResponse.class).list();
  }

  public long countMine(UUID clubId, UUID memberId) {
    return jdbcClient.sql("SELECT count(*) " + FROM_MINE).param("clubId", clubId).param("memberId", memberId).query(Long.class).single();
  }

  public Optional<ClubGuideResponse> findMine(UUID clubId, UUID id, UUID memberId) {
    return jdbcClient.sql(SELECT_MINE + " WHERE t.id = :id")
        .param("clubId", clubId).param("memberId", memberId).param("id", id)
        .query(ClubGuideResponse.class).optional();
  }

  public List<ClubGuideResponse> findUnread(UUID clubId, UUID memberId) {
    return jdbcClient.sql(SELECT_MINE + """
             WHERE NOT EXISTS (SELECT 1 FROM club_guide_read r WHERE r.guide_id = t.id AND r.member_id = :memberId)
            ORDER BY t.created_at DESC, t.id""")
        .param("clubId", clubId).param("memberId", memberId)
        .query(ClubGuideResponse.class).list();
  }

  // 여는 사이에 지운 안내에 읽음을 남기려다 오류가 나지 않게 안내를 잡고 넣는다
  public void read(UUID id, UUID memberId) {
    jdbcClient.sql("""
            INSERT INTO club_guide_read (guide_id, member_id)
            SELECT id, :memberId FROM club_guide WHERE id = :id FOR KEY SHARE ON CONFLICT DO NOTHING""")
        .param("memberId", memberId).param("id", id)
        .update();
  }

  private AdminClubGuideResponse toGuide(ResultSet rs) throws SQLException {
    return new AdminClubGuideResponse(rs.getObject("id", UUID.class), rs.getString("title"), rs.getString("content"),
        rs.getBoolean("president_only"), ClubLeaderRepository.toClubs(rs), rs.getString("sent_by"), rs.getTimestamp("created_at").toInstant(),
        rs.getInt("read_count"), rs.getInt("total"), rs.getObject("reminded_on", LocalDate.class), null);
  }
}
