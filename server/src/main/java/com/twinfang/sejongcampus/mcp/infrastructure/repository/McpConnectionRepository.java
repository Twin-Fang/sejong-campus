package com.twinfang.sejongcampus.mcp.infrastructure.repository;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.security.oauth2.core.endpoint.OAuth2AuthorizationRequest;
import org.springframework.stereotype.Repository;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.json.JsonMapper;

/** 학생이 허용한 연결. 토큰을 만들고 바꾸는 일은 라이브러리가 HashedAuthorizationService로 한다 */
@Repository
@RequiredArgsConstructor
public class McpConnectionRepository {

  private static final int MAX_ROWS = 200;
  private static final String CONNECTION = """
      SELECT * FROM (SELECT a.id, a.member_id, m.student_id, m.name AS student_name, c.client_name,
        a.attributes,
        a.authorized_scopes AS scopes, a.created_at, a.last_used_at
      FROM oauth2_authorization a JOIN oauth2_registered_client c ON c.id = a.registered_client_id JOIN member m ON m.id = a.member_id
      WHERE a.access_token_value IS NOT NULL) v
      """;

  private final JdbcClient jdbcClient;
  private final JsonMapper jsonMapper;

  /** clientName은 앱이 스스로 적은 이름이다. scopes는 쉼표로 이은 값이다 */
  public record McpConnection(String id, UUID memberId, String studentId, String studentName, String clientName, String redirectUri, String scopes,
      Instant createdAt, Instant lastUsedAt) {
  }

  public List<McpConnection> findByMember(UUID memberId) {
    return jdbcClient.sql(CONNECTION + "WHERE v.member_id = :memberId ORDER BY v.created_at DESC")
        .param("memberId", memberId).query(this::toConnection).list();
  }

  /** keyword는 학번, 이름, 앱 이름의 일부다 */
  public List<McpConnection> search(String keyword) {
    return jdbcClient.sql(CONNECTION + """
            WHERE strpos(lower(v.student_id || ' ' || v.student_name || ' ' || v.client_name), lower(:keyword)) > 0
            ORDER BY coalesce(v.last_used_at, v.created_at) DESC, v.id LIMIT :limit""")
        .param("keyword", keyword).param("limit", MAX_ROWS).query(this::toConnection).list();
  }

  public Optional<McpConnection> find(String id) {
    return jdbcClient.sql(CONNECTION + "WHERE v.id = :id").param("id", id).query(this::toConnection).optional();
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

  // SQL에서 jsonb로 바꾸면 담지 못하는 글자가 한 행에만 있어도 목록 전체가 실패한다. 읽지 못한 행은 주소만 비워서 끊을 수 있게 둔다
  private McpConnection toConnection(ResultSet rs, int row) throws SQLException {
    String redirectUri;
    try {
      redirectUri = jsonMapper.readTree(rs.getString("attributes")).path(OAuth2AuthorizationRequest.class.getName()).path("redirectUri").asString("");
    } catch (JacksonException e) {
      redirectUri = "";
    }
    Timestamp lastUsedAt = rs.getTimestamp("last_used_at");
    return new McpConnection(rs.getString("id"), rs.getObject("member_id", UUID.class), rs.getString("student_id"), rs.getString("student_name"),
        rs.getString("client_name"), redirectUri, rs.getString("scopes"), rs.getTimestamp("created_at").toInstant(), lastUsedAt == null ? null : lastUsedAt.toInstant());
  }
}
