package com.twinfang.sejongcampus.club.infrastructure.repository;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 운영진, 저장, 넘기기 코드처럼 회원과 동아리를 잇는 자료 */
@Repository
@RequiredArgsConstructor
public class ClubMemberRepository {

  private final JdbcClient jdbcClient;

  public record Manager(UUID id, UUID memberId, String studentId, String name, String role) {
  }

  public record ManagedClub(UUID clubId, String name, String role) {
  }

  public record PendingApplication(UUID id, UUID clubId, String clubName, String studentId, String memberName, String major,
      String role, String evidence, Instant createdAt) {
  }

  public record SavedRecruit(UUID memberId, String clubName, LocalDate startsOn, LocalDate endsOn) {
  }

  public Optional<String> findRole(UUID clubId, UUID memberId) {
    return jdbcClient.sql("SELECT role FROM club_manager WHERE club_id = :clubId AND member_id = :memberId")
        .param("clubId", clubId).param("memberId", memberId)
        .query(String.class).optional();
  }

  public List<ManagedClub> findManaged(UUID memberId) {
    return jdbcClient.sql("""
            SELECT m.club_id, c.name, m.role FROM club_manager m JOIN club c ON c.id = m.club_id
            WHERE m.member_id = :memberId ORDER BY c.name""")
        .param("memberId", memberId)
        .query(ManagedClub.class).list();
  }

  public List<Manager> findManagers(UUID clubId) {
    return jdbcClient.sql("""
            SELECT m.id, m.member_id, b.student_id, b.name, m.role FROM club_manager m JOIN member b ON b.id = m.member_id
            WHERE m.club_id = :clubId ORDER BY m.created_at""")
        .param("clubId", clubId)
        .query(Manager.class).list();
  }

  public void addManager(UUID clubId, UUID memberId, String role) {
    jdbcClient.sql("""
            INSERT INTO club_manager (club_id, member_id, role) VALUES (:clubId, :memberId, :role)
            ON CONFLICT (club_id, member_id) DO NOTHING""")
        .param("clubId", clubId).param("memberId", memberId).param("role", role)
        .update();
  }

  public int removeManager(UUID clubId, UUID memberId) {
    return jdbcClient.sql("DELETE FROM club_manager WHERE club_id = :clubId AND member_id = :memberId")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }

  public List<UUID> findSaved(UUID memberId) {
    return jdbcClient.sql("SELECT club_id FROM saved_club WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query(UUID.class).list();
  }

  public void save(UUID clubId, UUID memberId) {
    jdbcClient.sql("INSERT INTO saved_club (club_id, member_id) VALUES (:clubId, :memberId) ON CONFLICT DO NOTHING")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }

  public void unsave(UUID clubId, UUID memberId) {
    jdbcClient.sql("DELETE FROM saved_club WHERE club_id = :clubId AND member_id = :memberId")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }

  public void createCode(UUID memberId, String code) {
    jdbcClient.sql("INSERT INTO club_transfer_code (member_id, code) VALUES (:memberId, :code) ON CONFLICT (member_id) DO NOTHING")
        .param("memberId", memberId).param("code", code)
        .update();
  }

  public String getCode(UUID memberId) {
    return jdbcClient.sql("SELECT code FROM club_transfer_code WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query(String.class).single();
  }

  public Optional<UUID> findByCode(String code) {
    return jdbcClient.sql("SELECT member_id FROM club_transfer_code WHERE code = :code")
        .param("code", code)
        .query(UUID.class).optional();
  }

  public List<PendingApplication> findPending() {
    return jdbcClient.sql("""
            SELECT a.id, a.club_id, c.name AS club_name, b.student_id, b.name AS member_name, b.major, a.role, a.evidence, a.created_at
            FROM club_application a JOIN club c ON c.id = a.club_id JOIN member b ON b.id = a.member_id
            WHERE a.status = 'PENDING' ORDER BY a.created_at""")
        .query(PendingApplication.class).list();
  }

  /** 저장한 동아리의 모집 가운데 오늘 시작하거나, 오늘이나 closingOn에 끝나는 것 */
  public List<SavedRecruit> findRecruitsToNotify(LocalDate today, LocalDate closingOn) {
    return jdbcClient.sql("""
            SELECT s.member_id, c.name AS club_name, p.starts_on, p.ends_on
            FROM saved_club s JOIN club c ON c.id = s.club_id JOIN club_post p ON p.club_id = c.id
            WHERE p.type = 'RECRUIT' AND p.hidden_at IS NULL AND p.starts_on <= :today
              AND (p.starts_on = :today OR p.ends_on IN (:today, :closingOn))
            ORDER BY p.ends_on NULLS LAST, c.name""")
        .param("today", today).param("closingOn", closingOn)
        .query(SavedRecruit.class).list();
  }
}
