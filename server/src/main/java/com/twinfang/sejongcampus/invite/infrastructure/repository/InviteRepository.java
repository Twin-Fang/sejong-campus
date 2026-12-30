package com.twinfang.sejongcampus.invite.infrastructure.repository;

import com.twinfang.sejongcampus.invite.application.dto.response.AdminInviteResponse;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class InviteRepository {

  private static final String SELECT = """
      SELECT i.id, i.inviter_id, a.name AS inviter_name, a.student_id AS inviter_student_id, i.inviter_amount, i.inviter_taken,
        i.invitee_id, b.name AS invitee_name, b.student_id AS invitee_student_id, i.invitee_amount, i.invitee_taken,
        i.taken_at, i.taken_reason, i.created_at
      """;
  private static final String FROM = """
      FROM invite i LEFT JOIN member a ON a.id = i.inviter_id LEFT JOIN member b ON b.id = i.invitee_id
      """;
  private static final String MATCHES = """
      WHERE :query = '' OR starts_with(a.student_id, :query) OR starts_with(a.name, :query)
        OR starts_with(b.student_id, :query) OR starts_with(b.name, :query)
      """;

  private final JdbcClient jdbcClient;

  public Optional<String> findCode(UUID memberId) {
    return jdbcClient.sql("SELECT code FROM invite_code WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query(String.class)
        .optional();
  }

  /** 이미 코드가 있거나 다른 학생의 코드와 겹치면 만들지 않는다 */
  public void createCode(UUID memberId, String code) {
    jdbcClient.sql("INSERT INTO invite_code (code, member_id) VALUES (:code, :memberId) ON CONFLICT DO NOTHING")
        .param("code", code)
        .param("memberId", memberId)
        .update();
  }

  public boolean existsCode(String code) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM invite_code WHERE code = :code)")
        .param("code", code)
        .query(Boolean.class)
        .single();
  }

  /** 초대한 학생. 보상을 주는 동안 탈퇴하지 못하게 잠근다. 이미 탈퇴했으면 비어 있다 */
  public Optional<Inviter> lockInviter(String code) {
    return jdbcClient.sql("""
            SELECT id, student_id FROM member WHERE id = (SELECT member_id FROM invite_code WHERE code = :code)
            FOR KEY SHARE""")
        .param("code", code)
        .query(Inviter.class)
        .optional();
  }

  /** 초대는 학생마다 한 번만 남긴다. 이미 있으면 false다 */
  public boolean record(UUID inviterId, int inviterAmount, UUID inviteeId, int inviteeAmount) {
    return jdbcClient.sql("""
            INSERT INTO invite (inviter_id, inviter_amount, invitee_id, invitee_amount)
            VALUES (CAST(:inviterId AS uuid), :inviterAmount, :inviteeId, :inviteeAmount) ON CONFLICT DO NOTHING""")
        .param("inviterId", inviterId == null ? null : inviterId.toString())
        .param("inviterAmount", inviterAmount)
        .param("inviteeId", inviteeId)
        .param("inviteeAmount", inviteeAmount)
        .update() == 1;
  }

  /** 회수한 초대는 뺀다 */
  public Total sumByInviter(UUID memberId) {
    return jdbcClient.sql("""
            SELECT count(*) AS friends, coalesce(sum(inviter_amount), 0) AS received FROM invite
            WHERE inviter_id = :memberId AND taken_at IS NULL""")
        .param("memberId", memberId)
        .query(Total.class)
        .single();
  }

  /** query는 두 학생의 학번이나 이름의 앞부분이다 */
  public Page<AdminInviteResponse> search(String query, Pageable pageable) {
    List<AdminInviteResponse> found = jdbcClient.sql(
            SELECT + FROM + MATCHES + "ORDER BY i.created_at DESC, i.id LIMIT :size OFFSET :offset")
        .param("query", query)
        .param("size", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(AdminInviteResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) " + FROM + MATCHES).param("query", query).query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }

  public Optional<AdminInviteResponse> findForUpdate(UUID id) {
    return jdbcClient.sql(SELECT + FROM + "WHERE i.id = :id FOR UPDATE OF i")
        .param("id", id)
        .query(AdminInviteResponse.class)
        .optional();
  }

  public void markTaken(UUID id, int inviterTaken, int inviteeTaken, String reason) {
    jdbcClient.sql("""
            UPDATE invite SET inviter_taken = :inviterTaken, invitee_taken = :inviteeTaken, taken_reason = :reason, taken_at = now()
            WHERE id = :id""")
        .param("id", id)
        .param("inviterTaken", inviterTaken)
        .param("inviteeTaken", inviteeTaken)
        .param("reason", reason)
        .update();
  }

  public record Inviter(UUID id, String studentId) {
  }

  public record Total(long friends, long received) {
  }
}
