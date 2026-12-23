package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.NotificationResponse;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.core.NotificationType;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 알림 문구는 저장하지 않고 읽을 때 댓글에서 가져온다. 볼 수 없는 글과 댓글의 알림은 보이지 않는다
@Repository
@RequiredArgsConstructor
public class CommunityNotificationRepository {

  private static final String FROM_VISIBLE = """
      FROM community_notification n
      JOIN community_comment c ON c.id = n.comment_id
      JOIN community_post p ON p.id = c.post_id
      JOIN member m ON m.id = c.member_id
      LEFT JOIN community_anonymous a ON a.post_id = c.post_id AND a.member_id = c.member_id
      WHERE n.member_id = :viewerId AND """ + CommunityVisibility.COMMENT + " AND " + CommunityVisibility.POST;

  private static final String SELECT_VISIBLE = """
      SELECT n.id, n.type, n.read_at, n.created_at, p.id AS post_id, p.title, c.content, c.author_display,
        m.student_id, m.major, m.name AS member_name, a.number
      """ + FROM_VISIBLE;

  private final JdbcClient jdbcClient;

  public record Receiver(UUID id, UUID memberId) {
  }

  // 답글은 댓글 쓴 학생에게, 댓글과 답글은 글쓴이에게 알린다. 둘이 같으면 답글 알림 하나만 남기고, 내가 쓴 것은 알리지 않는다
  public void create(UUID commentId) {
    jdbcClient.sql("""
            INSERT INTO community_notification (member_id, comment_id, type)
            SELECT parent.member_id, c.id, 'REPLY'
            FROM community_comment c JOIN community_comment parent ON parent.id = c.parent_id
            WHERE c.id = :commentId AND parent.member_id <> c.member_id
            UNION ALL
            SELECT p.member_id, c.id, 'COMMENT'
            FROM community_comment c JOIN community_post p ON p.id = c.post_id
            LEFT JOIN community_comment parent ON parent.id = c.parent_id
            WHERE c.id = :commentId AND p.member_id <> c.member_id AND p.member_id IS DISTINCT FROM parent.member_id""")
        .param("commentId", commentId)
        .update();
  }

  // 댓글 하나로 생긴 알림과 받는 학생
  public List<Receiver> findReceivers(UUID commentId) {
    return jdbcClient.sql("SELECT id, member_id FROM community_notification WHERE comment_id = :commentId")
        .param("commentId", commentId)
        .query(Receiver.class)
        .list();
  }

  // 받는 학생이 볼 수 없는 댓글이면 비어 있다
  public Optional<NotificationResponse> findVisible(Receiver receiver) {
    return jdbcClient.sql(SELECT_VISIBLE + " AND n.id = :id")
        .param("viewerId", receiver.memberId())
        .param("id", receiver.id())
        .query(this::toResponse)
        .optional();
  }

  public Page<NotificationResponse> find(UUID memberId, Pageable pageable) {
    List<NotificationResponse> notifications = jdbcClient.sql(
            SELECT_VISIBLE + " ORDER BY n.created_at DESC, n.id LIMIT :limit OFFSET :offset")
        .param("viewerId", memberId)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(this::toResponse)
        .list();
    long total = jdbcClient.sql("SELECT count(*) " + FROM_VISIBLE)
        .param("viewerId", memberId)
        .query(Long.class)
        .single();
    return new PageImpl<>(notifications, pageable, total);
  }

  public int countUnread(UUID memberId) {
    return jdbcClient.sql("SELECT count(*) " + FROM_VISIBLE + " AND n.read_at IS NULL")
        .param("viewerId", memberId)
        .query(Integer.class)
        .single();
  }

  public void read(UUID memberId, UUID notificationId) {
    jdbcClient.sql("""
            UPDATE community_notification SET read_at = now()
            WHERE id = :notificationId AND member_id = :memberId AND read_at IS NULL""")
        .param("notificationId", notificationId)
        .param("memberId", memberId)
        .update();
  }

  public void readAll(UUID memberId) {
    jdbcClient.sql("UPDATE community_notification SET read_at = now() WHERE member_id = :memberId AND read_at IS NULL")
        .param("memberId", memberId)
        .update();
  }

  private NotificationResponse toResponse(ResultSet rs, int row) throws SQLException {
    return new NotificationResponse(rs.getObject("id", UUID.class),
        NotificationType.valueOf(rs.getString("type")), rs.getObject("post_id", UUID.class), rs.getString("title"),
        AuthorDisplay.valueOf(rs.getString("author_display")).label(rs.getString("student_id"), rs.getString("major"),
            rs.getString("member_name"), rs.getObject("number", Integer.class)),
        rs.getString("content"), rs.getTimestamp("read_at") != null, rs.getTimestamp("created_at").toInstant());
  }
}
