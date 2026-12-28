package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.application.dto.request.ClubNoticeRequest;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.PersonState;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 부원 공지와 읽음 */
@Repository
@RequiredArgsConstructor
public class ClubNoticeRepository {

  private static final String SELECT = """
      SELECT n.id, n.title, n.content, a.student_id AS author_student_id, a.major AS author_major, a.name AS author_name,
        n.reminded_on, n.created_at, n.updated_at,
        EXISTS (SELECT 1 FROM club_notice_read r WHERE r.notice_id = n.id AND r.member_id = CAST(:memberId AS uuid)) AS read,
        (SELECT count(*) FROM club_notice_read r JOIN club_person p ON p.member_id = r.member_id
          WHERE r.notice_id = n.id AND p.club_id = :clubId) AS read_count
      FROM club_notice n LEFT JOIN member a ON a.id = n.author_id
      WHERE n.club_id = :clubId
      """;

  private final JdbcClient jdbcClient;

  /** author로 시작하는 값은 쓴 사람이 탈퇴했으면 모두 null이다 */
  public record NoticeRow(UUID id, String title, String content, String authorStudentId, String authorMajor, String authorName,
      LocalDate remindedOn, Instant createdAt, Instant updatedAt, boolean read, int readCount) {
  }

  /** memberId는 읽었는지 볼 사람이고, 관리자가 보면 null이다 */
  public List<NoticeRow> findAll(UUID clubId, UUID memberId, int limit, long offset) {
    return jdbcClient.sql(SELECT + "ORDER BY n.created_at DESC, n.id LIMIT :limit OFFSET :offset")
        .param("clubId", clubId).param("memberId", memberId).param("limit", limit).param("offset", offset)
        .query(NoticeRow.class).list();
  }

  public Optional<NoticeRow> find(UUID clubId, UUID id, UUID memberId) {
    return jdbcClient.sql(SELECT + "AND n.id = :id")
        .param("clubId", clubId).param("memberId", memberId).param("id", id)
        .query(NoticeRow.class).optional();
  }

  public long count(UUID clubId) {
    return jdbcClient.sql("SELECT count(*) FROM club_notice WHERE club_id = :clubId").param("clubId", clubId).query(Long.class).single();
  }

  public int countUnread(UUID clubId, UUID memberId) {
    return jdbcClient.sql("""
            SELECT count(*) FROM club_notice n WHERE n.club_id = :clubId
              AND NOT EXISTS (SELECT 1 FROM club_notice_read r WHERE r.notice_id = n.id AND r.member_id = :memberId)""")
        .param("clubId", clubId).param("memberId", memberId)
        .query(Integer.class).single();
  }

  /** done은 읽었는지다 */
  public List<PersonState> findPeople(UUID clubId, UUID id) {
    return jdbcClient.sql("""
            SELECT b.id AS member_id, b.student_id, b.major, b.name, b.avatar, b.photo_url,
              EXISTS (SELECT 1 FROM club_notice_read r WHERE r.notice_id = :id AND r.member_id = b.id) AS done
            FROM club_person p JOIN member b ON b.id = p.member_id WHERE p.club_id = :clubId ORDER BY b.student_id""")
        .param("clubId", clubId).param("id", id)
        .query(PersonState.class).list();
  }

  /** authorId는 관리자가 쓰면 null이다 */
  public UUID create(UUID clubId, UUID authorId, ClubNoticeRequest request) {
    return jdbcClient.sql("""
            INSERT INTO club_notice (club_id, author_id, title, content)
            VALUES (:clubId, CAST(:authorId AS uuid), :title, :content) RETURNING id""")
        .param("clubId", clubId).param("authorId", authorId).param("title", request.title()).param("content", request.content())
        .query(UUID.class).single();
  }

  public void update(UUID id, ClubNoticeRequest request) {
    jdbcClient.sql("UPDATE club_notice SET title = :title, content = :content, updated_at = now() WHERE id = :id")
        .param("title", request.title()).param("content", request.content()).param("id", id)
        .update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("DELETE FROM club_notice WHERE id = :id").param("id", id).update();
  }

  // 여는 사이에 지운 공지에 읽음을 남기려다 오류가 나지 않게 공지를 잡고 넣는다
  public void read(UUID id, UUID memberId) {
    jdbcClient.sql("""
            INSERT INTO club_notice_read (notice_id, member_id)
            SELECT id, :memberId FROM club_notice WHERE id = :id FOR KEY SHARE ON CONFLICT DO NOTHING""")
        .param("memberId", memberId).param("id", id)
        .update();
  }

  public void markReminded(UUID id, LocalDate today) {
    jdbcClient.sql("UPDATE club_notice SET reminded_on = :today WHERE id = :id").param("today", today).param("id", id).update();
  }

  /** 부원도 운영진도 아니면 읽음을 지운다 */
  public void deleteOutsider(UUID clubId, UUID memberId) {
    jdbcClient.sql("""
            DELETE FROM club_notice_read r USING club_notice n
            WHERE n.id = r.notice_id AND n.club_id = :clubId AND r.member_id = :memberId
              AND NOT EXISTS (SELECT 1 FROM club_person p WHERE p.club_id = :clubId AND p.member_id = :memberId)""")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }
}
