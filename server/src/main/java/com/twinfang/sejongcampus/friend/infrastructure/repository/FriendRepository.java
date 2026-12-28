package com.twinfang.sejongcampus.friend.infrastructure.repository;

import com.twinfang.sejongcampus.friend.application.dto.response.FriendResponse;
import com.twinfang.sejongcampus.friend.core.FriendRelation;
import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class FriendRepository {

  private static final String SELECT = """
      SELECT m.id, m.name, m.student_id, m.major, m.avatar, m.photo_url, CASE WHEN f.id IS NULL THEN 'NONE' WHEN f.status = 'ACCEPTED' THEN 'FRIEND'
        WHEN f.requester_id = :viewerId THEN 'REQUESTED' ELSE 'RECEIVED' END AS relation
      FROM member m LEFT JOIN friendship f
        ON (f.requester_id = :viewerId AND f.addressee_id = m.id) OR (f.addressee_id = :viewerId AND f.requester_id = m.id)
      """;
  /** 새로 이어질 수 있는 학생. 익명 글에서 한 차단은 빼서, 그 글을 누가 썼는지 드러나지 않게 한다 */
  public static final String REACHABLE = """
      m.id <> :viewerId AND m.consented_at IS NOT NULL
        AND NOT EXISTS (SELECT 1 FROM suspension s WHERE s.student_id = m.student_id AND s.scope = 'SERVICE'
          AND s.lifted_at IS NULL AND (s.ends_at IS NULL OR s.ends_at > now()))
        AND NOT EXISTS (SELECT 1 FROM community_block k WHERE NOT k.anonymous
          AND ((k.member_id = :viewerId AND k.blocked_member_id = m.id) OR (k.member_id = m.id AND k.blocked_member_id = :viewerId)))
      """;

  private final JdbcClient jdbcClient;

  /** 두 회원의 사이를 바꾸는 동안 서로 요청하거나 차단하는 일을 기다리게 한다. 회원을 가리키는 줄을 넣는 일은 막지 않는다 */
  public void lock(UUID first, UUID second) {
    jdbcClient.sql("SELECT id FROM member WHERE id IN (:first, :second) ORDER BY id FOR NO KEY UPDATE")
        .param("first", first)
        .param("second", second)
        .query(UUID.class)
        .list();
  }

  public List<FriendResponse> search(UUID viewerId, String keyword, int limit) {
    return jdbcClient.sql(SELECT + "WHERE (m.student_id = :keyword OR m.name = :keyword) AND m.searchable AND " + REACHABLE
            + "ORDER BY m.student_id DESC LIMIT :limit")
        .param("viewerId", viewerId)
        .param("keyword", keyword)
        .param("limit", limit)
        .query((rs, row) -> toResponse(rs))
        .list();
  }

  public Optional<FriendResponse> findReachable(UUID viewerId, UUID memberId) {
    return jdbcClient.sql(SELECT + "WHERE m.id = :memberId AND " + REACHABLE)
        .param("viewerId", viewerId)
        .param("memberId", memberId)
        .query((rs, row) -> toResponse(rs))
        .optional();
  }

  public List<FriendResponse> findReachable(UUID viewerId, Collection<UUID> memberIds) {
    return jdbcClient.sql(SELECT + "WHERE m.id IN (:memberIds) AND " + REACHABLE + "ORDER BY m.name, m.id")
        .param("viewerId", viewerId)
        .param("memberIds", memberIds)
        .query((rs, row) -> toResponse(rs))
        .list();
  }

  public List<FriendResponse> findFriends(UUID viewerId) {
    return jdbcClient.sql(SELECT + "WHERE f.status = 'ACCEPTED' ORDER BY m.name, m.id")
        .param("viewerId", viewerId)
        .query((rs, row) -> toResponse(rs))
        .list();
  }

  /** 받은 요청과 보낸 요청. 새것부터 준다 */
  public List<FriendResponse> findRequests(UUID viewerId) {
    return jdbcClient.sql(SELECT + "WHERE f.status = 'PENDING' AND " + REACHABLE + "ORDER BY f.created_at DESC, f.id")
        .param("viewerId", viewerId)
        .query((rs, row) -> toResponse(rs))
        .list();
  }

  public List<UUID> findFriendIds(UUID memberId) {
    return jdbcClient.sql("""
            SELECT CASE WHEN requester_id = :memberId THEN addressee_id ELSE requester_id END FROM friendship
            WHERE status = 'ACCEPTED' AND (requester_id = :memberId OR addressee_id = :memberId)""")
        .param("memberId", memberId)
        .query(UUID.class)
        .list();
  }

  public boolean isAccepted(UUID id) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM friendship WHERE id = :id AND status = 'ACCEPTED')")
        .param("id", id)
        .query(Boolean.class)
        .single();
  }

  public void request(UUID id, UUID requesterId, UUID addresseeId) {
    jdbcClient.sql("INSERT INTO friendship (id, requester_id, addressee_id, status) VALUES (:id, :requesterId, :addresseeId, 'PENDING')")
        .param("id", id)
        .param("requesterId", requesterId)
        .param("addresseeId", addresseeId)
        .update();
  }

  /** 요청이 있었으면 받은 것이 되고, 없었으면 바로 친구가 된다 */
  public void accept(UUID id, UUID requesterId, UUID addresseeId) {
    jdbcClient.sql("""
            INSERT INTO friendship (id, requester_id, addressee_id, status, accepted_at)
            VALUES (:id, :requesterId, :addresseeId, 'ACCEPTED', now())
            ON CONFLICT (id) DO UPDATE SET status = 'ACCEPTED', accepted_at = now()""")
        .param("id", id)
        .param("requesterId", requesterId)
        .param("addresseeId", addresseeId)
        .update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("DELETE FROM friendship WHERE id = :id").param("id", id).update();
  }

  private FriendResponse toResponse(ResultSet rs) throws SQLException {
    return new FriendResponse(rs.getObject("id", UUID.class), rs.getString("name"), AdmissionYear.of(rs.getString("student_id")),
        rs.getString("major"), Avatar.valueOf(rs.getString("avatar")), rs.getString("photo_url"), FriendRelation.valueOf(rs.getString("relation")));
  }
}
