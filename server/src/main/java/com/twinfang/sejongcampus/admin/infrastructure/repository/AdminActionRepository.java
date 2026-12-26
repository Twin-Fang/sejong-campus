package com.twinfang.sejongcampus.admin.infrastructure.repository;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminActionResponse;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class AdminActionRepository {

  private final JdbcClient jdbcClient;

  public void insert(String admin, AdminActionType type, String studentId, String detail) {
    insert(admin, type, studentId, detail, null);
  }

  /** targetId는 그 글의 화면에 처리한 기록을 보여 줄 때만 적고, 아니면 null이다 */
  public void insert(String admin, AdminActionType type, String studentId, String detail, UUID targetId) {
    jdbcClient.sql("""
            INSERT INTO admin_action (admin_name, type, student_id, detail, target_id)
            VALUES (:admin, :type, :studentId, :detail, :targetId)""")
        .param("admin", admin)
        .param("type", type.name())
        .param("studentId", studentId)
        .param("detail", detail)
        .param("targetId", targetId)
        .update();
  }

  // 게시판이나 설정처럼 학생이 없는 일
  public void insert(String admin, AdminActionType type, String detail) {
    insert(admin, type, "", detail);
  }

  // 처리할 때마다 상세를 다시 읽으므로, 10분 안에 다시 본 것은 한 번으로 남긴다
  public void insertView(String admin, String studentId) {
    jdbcClient.sql("""
            INSERT INTO admin_action (admin_name, type, student_id)
            SELECT :admin, 'VIEW', :studentId
            WHERE NOT EXISTS (SELECT 1 FROM admin_action WHERE admin_name = :admin AND type = 'VIEW'
              AND student_id = :studentId AND created_at > now() - interval '10 minutes')""")
        .param("admin", admin)
        .param("studentId", studentId)
        .update();
  }

  /** 한 대상에 한 일을 최근 것부터 */
  public List<AdminActionResponse> findByTarget(UUID targetId) {
    return jdbcClient.sql("""
            SELECT id, admin_name, type, student_id, detail, created_at FROM admin_action
            WHERE target_id = :targetId ORDER BY id DESC LIMIT 200""")
        .param("targetId", targetId)
        .query(AdminActionResponse.class)
        .list();
  }

  /** 이름이 prefix로 시작하는 종류의 일을 최근 것부터 */
  public List<AdminActionResponse> findRecent(String prefix, int limit) {
    return jdbcClient.sql("""
            SELECT id, admin_name, type, student_id, detail, created_at FROM admin_action
            WHERE starts_with(type, :prefix) ORDER BY id DESC LIMIT :limit""")
        .param("prefix", prefix)
        .param("limit", limit)
        .query(AdminActionResponse.class)
        .list();
  }

  public Page<AdminActionResponse> findAll(Pageable pageable) {
    List<AdminActionResponse> found = jdbcClient.sql("""
            SELECT id, admin_name, type, student_id, detail, created_at FROM admin_action
            ORDER BY id DESC LIMIT :size OFFSET :offset""")
        .param("size", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(AdminActionResponse.class)
        .list();
    return new PageImpl<>(found, pageable, jdbcClient.sql("SELECT count(*) FROM admin_action").query(Long.class).single());
  }
}
