package com.twinfang.sejongcampus.appadmin.infrastructure.repository;

import com.twinfang.sejongcampus.appadmin.application.dto.response.AppAdminResponse;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class AppAdminRepository {

  private final JdbcClient jdbcClient;

  public List<AppAdminResponse> findAll() {
    return jdbcClient.sql("""
            SELECT m.id AS member_id, m.student_id, m.name, m.major, a.registered_by, a.registered_at, a.last_opened_at
            FROM app_admin a JOIN member m ON m.id = a.member_id ORDER BY a.registered_at""")
        .query(AppAdminResponse.class)
        .list();
  }

  /** 등록된 학생이면 이름을 준다 */
  public Optional<String> findName(UUID memberId) {
    return jdbcClient.sql("SELECT m.name FROM app_admin a JOIN member m ON m.id = a.member_id WHERE a.member_id = :memberId")
        .param("memberId", memberId)
        .query(String.class)
        .optional();
  }

  /** 이미 등록했으면 false다 */
  public boolean insert(UUID memberId, String registeredBy) {
    return jdbcClient.sql("""
            INSERT INTO app_admin (member_id, registered_by) VALUES (:memberId, :registeredBy)
            ON CONFLICT (member_id) DO NOTHING""")
        .param("memberId", memberId)
        .param("registeredBy", registeredBy)
        .update() > 0;
  }

  public boolean delete(UUID memberId) {
    return jdbcClient.sql("DELETE FROM app_admin WHERE member_id = :memberId").param("memberId", memberId).update() > 0;
  }

  public void updateLastOpenedAt(UUID memberId) {
    jdbcClient.sql("UPDATE app_admin SET last_opened_at = now() WHERE member_id = :memberId").param("memberId", memberId).update();
  }
}
