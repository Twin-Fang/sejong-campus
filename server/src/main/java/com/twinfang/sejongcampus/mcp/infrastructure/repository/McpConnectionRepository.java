package com.twinfang.sejongcampus.mcp.infrastructure.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 학생이 허용한 연결. 토큰을 만들고 바꾸는 일은 라이브러리가 HashedAuthorizationService로 한다 */
@Repository
@RequiredArgsConstructor
public class McpConnectionRepository {

  private static final int MAX_ROWS = 200;
  private static final String CONNECTION = """
      SELECT * FROM (SELECT a.id, a.member_id, m.student_id, m.name AS student_name, c.client_name,
        CAST(a.attributes AS jsonb) #>> '{org.springframework.security.oauth2.core.endpoint.OAuth2AuthorizationRequest,redirectUri}' AS redirect_uri,
        a.authorized_scopes AS scopes, a.created_at, a.last_used_at
      FROM oauth2_authorization a JOIN oauth2_registered_client c ON c.id = a.registered_client_id JOIN member m ON m.id = a.member_id
      WHERE a.access_token_value IS NOT NULL) v
      """;

  private final JdbcClient jdbcClient;

  /** clientName은 앱이 스스로 적은 이름이다. scopes는 쉼표로 이은 값이다 */
  public record McpConnection(String id, UUID memberId, String studentId, String studentName, String clientName, String redirectUri, String scopes,
      Instant createdAt, Instant lastUsedAt) {
  }

  public List<McpConnection> findByMember(UUID memberId) {
    return jdbcClient.sql(CONNECTION + "WHERE v.member_id = :memberId ORDER BY v.created_at DESC")
        .param("memberId", memberId).query(McpConnection.class).list();
  }

  /** keyword는 학번, 이름, 앱 이름의 일부다 */
  public List<McpConnection> search(String keyword) {
    return jdbcClient.sql(CONNECTION + """
            WHERE strpos(lower(v.student_id || ' ' || v.student_name || ' ' || v.client_name), lower(:keyword)) > 0
            ORDER BY coalesce(v.last_used_at, v.created_at) DESC, v.id LIMIT :limit""")
        .param("keyword", keyword).param("limit", MAX_ROWS).query(McpConnection.class).list();
  }

  public Optional<McpConnection> find(String id) {
    return jdbcClient.sql(CONNECTION + "WHERE v.id = :id").param("id", id).query(McpConnection.class).optional();
  }

  public void delete(String id) {
    jdbcClient.sql("DELETE FROM oauth2_authorization WHERE id = :id").param("id", id).update();
  }

  /** 부를 때마다 쓰지 않게 1분에 한 번만 적는다 */
  public void markUsed(String id) {
    jdbcClient.sql("""
            UPDATE oauth2_authorization SET last_used_at = now()
            WHERE id = :id AND (last_used_at IS NULL OR last_used_at < now() - INTERVAL '1 minute')""")
        .param("id", id).update();
  }

  public void markAllowed(String registeredClientId) {
    jdbcClient.sql("UPDATE oauth2_registered_client SET last_allowed_at = now() WHERE id = :id").param("id", registeredClientId).update();
  }

  /**
   * 허용하다 만 요청, 30일 동안 쓰지 않아 만료된 연결, 아무도 쓰지 않는 앱을 지운다.
   * 한 번 등록한 앱을 여러 학생이 함께 쓰는 곳(ChatGPT)이 있어서, 허용한 적이 있는 앱은 연결이 없어도 90일 동안 둔다
   */
  public void deleteOld() {
    jdbcClient.sql("""
            DELETE FROM oauth2_authorization
            WHERE access_token_value IS NULL AND created_at < now() - INTERVAL '30 minutes' OR refresh_token_expires_at < now()""").update();
    jdbcClient.sql("""
            DELETE FROM oauth2_registered_client c WHERE NOT EXISTS (SELECT 1 FROM oauth2_authorization a WHERE a.registered_client_id = c.id)
              AND coalesce(c.last_allowed_at + INTERVAL '90 days', c.client_id_issued_at + INTERVAL '1 day') < now()""").update();
    jdbcClient.sql("DELETE FROM oauth2_token_claim WHERE expires_at < now()").update();
    jdbcClient.sql("DELETE FROM mcp_request_count WHERE window_start < now() - INTERVAL '1 day'").update();
  }
}
