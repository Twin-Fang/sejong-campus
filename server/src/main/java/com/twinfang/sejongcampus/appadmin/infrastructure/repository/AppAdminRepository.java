package com.twinfang.sejongcampus.appadmin.infrastructure.repository;

import com.twinfang.sejongcampus.admin.core.AdminPermission;
import com.twinfang.sejongcampus.admin.core.CurrentAdmin;
import com.twinfang.sejongcampus.appadmin.application.dto.response.AppAdminResponse;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class AppAdminRepository {

  private final JdbcClient jdbcClient;

  public List<AppAdminResponse> findAll() {
    return jdbcClient.sql("""
            SELECT m.id AS member_id, m.student_id, m.name, m.major, a.registered_by, a.registered_at, a.last_opened_at,
                   a.owner, a.permissions
            FROM app_admin a JOIN member m ON m.id = a.member_id ORDER BY a.owner DESC, a.registered_at""")
        .query((rs, i) -> new AppAdminResponse(rs.getObject("member_id", UUID.class), rs.getString("student_id"), rs.getString("name"),
            rs.getString("major"), rs.getString("registered_by"), rs.getTimestamp("registered_at").toInstant(),
            Optional.ofNullable(rs.getTimestamp("last_opened_at")).map(Timestamp::toInstant).orElse(null),
            rs.getBoolean("owner"), permissions(rs)))
        .list();
  }

  /** 등록된 학생이면 이름을 준다 */
  public Optional<String> findName(UUID memberId) {
    return jdbcClient.sql("SELECT m.name FROM app_admin a JOIN member m ON m.id = a.member_id WHERE a.member_id = :memberId")
        .param("memberId", memberId)
        .query(String.class)
        .optional();
  }

  public Optional<CurrentAdmin> findAdmin(UUID memberId) {
    return jdbcClient.sql("SELECT m.name, a.owner, a.permissions FROM app_admin a JOIN member m ON m.id = a.member_id WHERE a.member_id = :memberId")
        .param("memberId", memberId)
        .query((rs, i) -> new CurrentAdmin(rs.getString("name"), rs.getBoolean("owner"), false, permissions(rs)))
        .optional();
  }

  /** 최고 관리자가 아닌 관리자의 권한을 바꾼다 */
  public void updatePermissions(UUID memberId, Set<AdminPermission> permissions) {
    jdbcClient.sql("UPDATE app_admin SET permissions = string_to_array(:permissions, ',') WHERE member_id = :memberId AND NOT owner")
        .param("memberId", memberId)
        .param("permissions", join(permissions))
        .update();
  }

  /** 최고 관리자는 한 명이라 지금 최고 관리자를 먼저 내린다 */
  public void updateOwner(UUID memberId) {
    jdbcClient.sql("UPDATE app_admin SET owner = false WHERE owner").update();
    jdbcClient.sql("UPDATE app_admin SET owner = true WHERE member_id = :memberId").param("memberId", memberId).update();
  }

  /** 이미 등록했으면 false다 */
  public boolean insert(UUID memberId, String registeredBy, Set<AdminPermission> permissions) {
    return jdbcClient.sql("""
            INSERT INTO app_admin (member_id, registered_by, permissions) VALUES (:memberId, :registeredBy, string_to_array(:permissions, ','))
            ON CONFLICT (member_id) DO NOTHING""")
        .param("memberId", memberId)
        .param("registeredBy", registeredBy)
        .param("permissions", join(permissions))
        .update() > 0;
  }

  public void delete(UUID memberId) {
    jdbcClient.sql("DELETE FROM app_admin WHERE member_id = :memberId AND NOT owner").param("memberId", memberId).update();
  }

  public void updateLastOpenedAt(UUID memberId) {
    jdbcClient.sql("UPDATE app_admin SET last_opened_at = now() WHERE member_id = :memberId").param("memberId", memberId).update();
  }

  private static Set<AdminPermission> permissions(ResultSet rs) throws SQLException {
    return AdminPermission.parse(List.of((String[]) rs.getArray("permissions").getArray()));
  }

  private static String join(Set<AdminPermission> permissions) {
    return permissions.stream().map(Enum::name).collect(Collectors.joining(","));
  }
}
