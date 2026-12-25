package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.request.CommentCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.response.CommentResponse;
import com.twinfang.sejongcampus.community.application.dto.response.MyCommentResponse;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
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

@Repository
@RequiredArgsConstructor
public class CommunityCommentRepository {

  // 글과 댓글의 작성자 표시가 다르면 글쓴이라고 알리지 않는다. 익명으로 쓴 글이나 댓글의 주인이 드러난다
  private static final String IS_POST_AUTHOR = "(c.member_id = p.member_id AND c.author_display = p.author_display)";

  private final JdbcClient jdbcClient;

  public record CommentRow(UUID parentId, CommentResponse comment) {
  }

  // 지웠거나 숨긴 댓글은 남은 답글이 있을 때만 가져온다
  public List<CommentRow> findComments(UUID postId, UUID viewerId) {
    return jdbcClient.sql("SELECT c.*, " + CommunityVisibility.COMMENT + " AS visible, m.student_id, m.major, m.name AS member_name, a.number, "
            + IS_POST_AUTHOR + """
             AS post_author,
              CASE WHEN c.author_display = 'FULL' AND m.introduction ->> 'published' = 'true' AND NOT m.profile_hidden THEN m.id END AS author_profile_id,
              (SELECT count(*) FROM community_comment_like l WHERE l.comment_id = c.id) AS like_count,
              EXISTS (SELECT 1 FROM community_comment_like l WHERE l.comment_id = c.id AND l.member_id = :viewerId) AS liked
            FROM community_comment c
            JOIN community_post p ON p.id = c.post_id
            LEFT JOIN member m ON m.id = c.member_id
            LEFT JOIN community_anonymous a ON a.post_id = c.post_id AND a.member_id = c.member_id
            WHERE c.post_id = :postId
              AND (""" + CommunityVisibility.COMMENT + """
                OR EXISTS (SELECT 1 FROM community_comment r WHERE r.parent_id = c.id AND """ + CommunityVisibility.REPLY + """
              ))
            ORDER BY c.created_at, c.id""")
        .param("viewerId", viewerId)
        .param("postId", postId)
        .query((rs, row) -> new CommentRow(rs.getObject("parent_id", UUID.class), toResponse(rs, viewerId)))
        .list();
  }

  public Page<MyCommentResponse> findMine(UUID memberId, Pageable pageable) {
    String from = """
         FROM community_comment c JOIN community_post p ON p.id = c.post_id
        WHERE c.member_id = :viewerId AND """ + CommunityVisibility.COMMENT + " AND " + CommunityVisibility.POST;
    List<MyCommentResponse> comments = jdbcClient.sql("SELECT c.id, c.post_id, p.title AS post_title, c.content, c.created_at " + from
            + " ORDER BY c.created_at DESC, c.id LIMIT :limit OFFSET :offset")
        .param("viewerId", memberId)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> new MyCommentResponse(rs.getObject("id", UUID.class), rs.getObject("post_id", UUID.class),
            rs.getString("post_title"), rs.getString("content"), rs.getTimestamp("created_at").toInstant()))
        .list();
    long total = jdbcClient.sql("SELECT count(*) " + from)
        .param("viewerId", memberId)
        .query(Long.class)
        .single();
    return new PageImpl<>(comments, pageable, total);
  }

  public boolean isVisible(UUID commentId, UUID viewerId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM community_comment c JOIN community_post p ON p.id = c.post_id "
            + "WHERE c.id = :commentId AND " + CommunityVisibility.COMMENT + " AND " + CommunityVisibility.POST + ")")
        .param("commentId", commentId)
        .param("viewerId", viewerId)
        .query(Boolean.class)
        .single();
  }

  // 답글은 한 단계만 있으므로 답글에는 답글을 달 수 없다
  public boolean canReply(UUID postId, UUID commentId, UUID viewerId) {
    return jdbcClient.sql("""
            SELECT EXISTS (SELECT 1 FROM community_comment c
              WHERE c.id = :commentId AND c.post_id = :postId AND c.parent_id IS NULL AND """ + CommunityVisibility.COMMENT + ")")
        .param("viewerId", viewerId)
        .param("commentId", commentId)
        .param("postId", postId)
        .query(Boolean.class)
        .single();
  }

  // 그사이 글을 지웠으면 비어 있다. 글을 잠가서 지우는 것과 동시에 쓴 댓글이 남지 않는다
  public Optional<UUID> create(UUID postId, UUID memberId, CommentCreateRequest request) {
    if (request.authorDisplay() == AuthorDisplay.ANONYMOUS) {
      assignAnonymousNumber(postId, memberId);
    }
    return jdbcClient.sql("""
            INSERT INTO community_comment (post_id, member_id, parent_id, content, author_display)
            SELECT p.id, :memberId, CAST(:parentId AS uuid), :content, :authorDisplay
            FROM community_post p WHERE p.id = :postId AND p.deleted_at IS NULL FOR SHARE RETURNING id""")
        .param("postId", postId)
        .param("memberId", memberId)
        .param("parentId", request.parentId())
        .param("content", request.content().strip())
        .param("authorDisplay", request.authorDisplay().name())
        .query(UUID.class)
        .optional();
  }

  public boolean update(UUID commentId, UUID memberId, String content) {
    return jdbcClient.sql("""
            UPDATE community_comment SET content = :content
            WHERE id = :commentId AND member_id = :memberId AND deleted_at IS NULL""")
        .param("content", content.strip())
        .param("commentId", commentId)
        .param("memberId", memberId)
        .update() > 0;
  }

  public boolean delete(UUID commentId, UUID memberId) {
    return jdbcClient.sql("""
            UPDATE community_comment SET deleted_at = now()
            WHERE id = :commentId AND member_id = :memberId AND deleted_at IS NULL""")
        .param("commentId", commentId)
        .param("memberId", memberId)
        .update() > 0;
  }

  // 회원을 지운 뒤에 부른다. 회원이 지워지면 댓글의 member_id가 비므로 탈퇴와 겹쳐 쓴 댓글도 빠지지 않는다.
  // 전에 지워서 내용이 남아 있던 댓글도 함께 비운다
  public void clearWithdrawn() {
    jdbcClient.sql("UPDATE community_comment SET content = '', deleted_at = coalesce(deleted_at, now()) WHERE member_id IS NULL AND content <> ''")
        .update();
  }

  public void like(UUID commentId, UUID memberId) {
    jdbcClient.sql("""
            INSERT INTO community_comment_like (comment_id, member_id) VALUES (:commentId, :memberId)
            ON CONFLICT DO NOTHING""")
        .param("commentId", commentId)
        .param("memberId", memberId)
        .update();
  }

  public void unlike(UUID commentId, UUID memberId) {
    jdbcClient.sql("DELETE FROM community_comment_like WHERE comment_id = :commentId AND member_id = :memberId")
        .param("commentId", commentId)
        .param("memberId", memberId)
        .update();
  }

  // 익명 글의 글쓴이가 익명으로 쓰면 번호 대신 글쓴이로 보이므로 번호를 쓰지 않는다.
  // 동시에 쓴 댓글이 같은 번호를 받지 않게 글을 잠근다
  private void assignAnonymousNumber(UUID postId, UUID memberId) {
    jdbcClient.sql("SELECT id FROM community_post WHERE id = :postId FOR UPDATE")
        .param("postId", postId)
        .query(UUID.class)
        .optional();
    jdbcClient.sql("""
            INSERT INTO community_anonymous (post_id, number, member_id)
            SELECT p.id, (SELECT coalesce(max(number), 0) + 1 FROM community_anonymous WHERE post_id = p.id), :memberId
            FROM community_post p
            WHERE p.id = :postId AND NOT (p.member_id = :memberId AND p.author_display = 'ANONYMOUS')
            ON CONFLICT (post_id, member_id) DO NOTHING""")
        .param("postId", postId)
        .param("memberId", memberId)
        .update();
  }

  private CommentResponse toResponse(ResultSet rs, UUID viewerId) throws SQLException {
    UUID id = rs.getObject("id", UUID.class);
    Integer number = rs.getObject("number", Integer.class);
    if (!rs.getBoolean("visible")) {
      return new CommentResponse(id, null, false, null, true, false, false, 0,
          rs.getTimestamp("created_at").toInstant(), null, List.of());
    }
    String author = AuthorDisplay.valueOf(rs.getString("author_display"))
        .label(rs.getString("student_id"), rs.getString("major"), rs.getString("member_name"), number);
    return new CommentResponse(id, author, rs.getBoolean("post_author"), rs.getString("content"), false,
        viewerId.equals(rs.getObject("member_id", UUID.class)), rs.getBoolean("liked"), rs.getInt("like_count"),
        rs.getTimestamp("created_at").toInstant(), rs.getObject("author_profile_id", UUID.class), List.of());
  }
}
