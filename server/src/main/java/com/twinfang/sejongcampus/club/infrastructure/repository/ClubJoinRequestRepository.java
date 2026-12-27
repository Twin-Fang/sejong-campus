package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.core.ClubJoinStatus;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 초대 링크로 들어온 가입 신청. 바꾸는 일은 동아리를 잠그고 부른다. 부원이나 운영진이 되면 ClubMemberRepository가 지운다 */
@Repository
@RequiredArgsConstructor
public class ClubJoinRequestRepository {

  private final JdbcClient jdbcClient;

  /** 학생이 보는 내 신청. rejectReason은 거절됐을 때만 있다 */
  public record MyRequest(ClubJoinStatus status, String rejectReason, Instant requestedAt) {
  }

  /** 운영진이 보는 신청 한 줄 */
  public record RequestRow(UUID id, String studentId, String name, String major, Instant requestedAt) {
  }

  public record WaitingClub(UUID clubId, String name, Instant requestedAt) {
  }

  public Optional<MyRequest> find(UUID clubId, UUID memberId) {
    return jdbcClient.sql("SELECT status, reject_reason, requested_at FROM club_join_request WHERE club_id = :clubId AND member_id = :memberId")
        .param("clubId", clubId).param("memberId", memberId)
        .query(MyRequest.class).optional();
  }

  /** 먼저 신청한 학생이 먼저다 */
  public List<RequestRow> findPending(UUID clubId) {
    return jdbcClient.sql("""
            SELECT r.id, b.student_id, b.name, b.major, r.requested_at FROM club_join_request r JOIN member b ON b.id = r.member_id
            WHERE r.club_id = :clubId AND r.status = 'PENDING' ORDER BY r.requested_at, r.id""")
        .param("clubId", clubId)
        .query(RequestRow.class).list();
  }

  public List<WaitingClub> findWaiting(UUID memberId) {
    return jdbcClient.sql("""
            SELECT r.club_id, c.name, r.requested_at FROM club_join_request r JOIN club c ON c.id = r.club_id
            WHERE r.member_id = :memberId AND r.status = 'PENDING' ORDER BY r.requested_at DESC""")
        .param("memberId", memberId)
        .query(WaitingClub.class).list();
  }

  /** 거절된 신청이 있으면 다시 신청한 것으로 바꾼다. 이미 기다리고 있으면 false다 */
  public boolean request(UUID clubId, UUID memberId) {
    return jdbcClient.sql("""
            INSERT INTO club_join_request (club_id, member_id) VALUES (:clubId, :memberId)
            ON CONFLICT (club_id, member_id) DO UPDATE SET status = 'PENDING', reject_reason = NULL, requested_at = now(), handled_at = NULL
            WHERE club_join_request.status = 'REJECTED'""")
        .param("clubId", clubId).param("memberId", memberId)
        .update() > 0;
  }

  /** 기다리는 신청이 없으면 false다 */
  public boolean cancel(UUID clubId, UUID memberId) {
    return jdbcClient.sql("DELETE FROM club_join_request WHERE club_id = :clubId AND member_id = :memberId AND status = 'PENDING'")
        .param("clubId", clubId).param("memberId", memberId)
        .update() > 0;
  }

  /** 기다리는 신청만 골라 지우고 신청한 회원을 준다 */
  public List<UUID> takePending(UUID clubId, List<UUID> ids) {
    return jdbcClient.sql("DELETE FROM club_join_request WHERE club_id = :clubId AND id IN (:ids) AND status = 'PENDING' RETURNING member_id")
        .param("clubId", clubId).param("ids", ids)
        .query(UUID.class).list();
  }

  /** 기다리는 신청만 거절하고 신청한 회원을 준다 */
  public List<UUID> reject(UUID clubId, List<UUID> ids, String reason) {
    return jdbcClient.sql("""
            UPDATE club_join_request SET status = 'REJECTED', reject_reason = :reason, handled_at = now()
            WHERE club_id = :clubId AND id IN (:ids) AND status = 'PENDING' RETURNING member_id""")
        .param("clubId", clubId).param("ids", ids).param("reason", reason)
        .query(UUID.class).list();
  }

  public int deleteRejected(int days) {
    return jdbcClient.sql("DELETE FROM club_join_request WHERE status = 'REJECTED' AND handled_at < now() - make_interval(days => :days)")
        .param("days", days)
        .update();
  }
}
