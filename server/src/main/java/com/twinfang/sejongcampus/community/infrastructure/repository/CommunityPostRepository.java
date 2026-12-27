package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.common.core.SearchQuery;
import com.twinfang.sejongcampus.common.infrastructure.repository.SearchSql;
import com.twinfang.sejongcampus.community.application.dto.request.PostCreateRequest;
import com.twinfang.sejongcampus.community.application.dto.request.PostUpdateRequest;
import com.twinfang.sejongcampus.community.application.dto.response.BoardResponse;
import com.twinfang.sejongcampus.community.application.dto.response.PostDetailResponse;
import com.twinfang.sejongcampus.community.application.dto.response.PostSummaryResponse;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.core.BoardSpace;
import com.twinfang.sejongcampus.gather.infrastructure.repository.GatherRepository;
import com.twinfang.sejongcampus.market.infrastructure.repository.MarketItemRepository;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 목록마다 좋아요 수, 댓글 수, 작성자 표시를 함께 읽어서 엔티티 없이 SQL로 읽고 쓴다
@Repository
@RequiredArgsConstructor
public class CommunityPostRepository {

  // 숫자 8자리인 학번만 앞 두 자리가 입학 연도다
  private static final String WRITABLE = """
      (NOT b.freshman_only OR EXISTS (SELECT 1 FROM member m WHERE m.id = :memberId
          AND m.student_id ~ '^[0-9]{8}$' AND left(m.student_id, 2) = to_char(now() AT TIME ZONE 'Asia/Seoul', 'YY')))""";
  private static final String SELECT_POST = """
      SELECT p.*, b.name AS board_name, m.student_id, m.major, m.name AS member_name,
        CASE WHEN p.author_display = 'FULL' AND m.introduction ->> 'published' = 'true' AND NOT m.profile_hidden THEN m.id END AS author_profile_id,
        (SELECT count(*) FROM community_post_like l WHERE l.post_id = p.id) AS like_count,
        (SELECT count(*) FROM community_comment c WHERE c.post_id = p.id AND """ + CommunityVisibility.COMMENT + """
        ) AS comment_count,
        (SELECT count(*) FROM stored_file f WHERE f.purpose = 'COMMUNITY_ATTACHMENT' AND f.target_id = p.id AND f.deleted_at IS NULL) AS file_count,
        (SELECT f.id FROM stored_file f WHERE f.purpose = 'COMMUNITY_ATTACHMENT' AND f.target_id = p.id AND f.deleted_at IS NULL
          AND f.file_type IN ('JPG', 'PNG', 'GIF', 'WEBP') ORDER BY f.sort_order LIMIT 1) AS image_id
      FROM community_post p
      JOIN community_board b ON b.id = p.board_id
      JOIN member m ON m.id = p.member_id
      """;
  private static final int PREVIEW_LENGTH = 100;
  private static final List<UUID> SERVICE_BOARD_IDS = List.of(MarketItemRepository.BOARD_ID, GatherRepository.BOARD_ID);

  private final JdbcClient jdbcClient;

  public List<BoardResponse> findBoards(UUID memberId) {
    return jdbcClient.sql("SELECT b.id, b.name, b.description, " + WRITABLE + " AS writable, b.space, b.topic FROM community_board b WHERE NOT b.hidden ORDER BY b.sort_order")
        .param("memberId", memberId)
        .query(BoardResponse.class)
        .list();
  }

  public boolean existsBoard(UUID boardId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM community_board WHERE id = :boardId AND NOT hidden)")
        .param("boardId", boardId)
        .query(Boolean.class)
        .single();
  }

  public boolean isWritableBoard(UUID boardId, UUID memberId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM community_board b WHERE b.id = :boardId AND " + WRITABLE + ")")
        .param("boardId", boardId)
        .param("memberId", memberId)
        .query(Boolean.class)
        .single();
  }

  // space, boardId, query, authorId는 비어 있으면 거르지 않는다. 장터와 같이 하기는 따로 보여 줘서 게시판이나 작성자를 고르지 않으면 뺀다
  public Page<PostSummaryResponse> findPosts(BoardSpace space, UUID boardId, SearchQuery query, UUID authorId, UUID viewerId, Pageable pageable) {
    String where = where(SearchSql.matches("p.title", "p.content"));
    Map<String, Object> params = filters(space, boardId, query, authorId, viewerId);
    List<PostSummaryResponse> posts = jdbcClient.sql(SELECT_POST + where + " ORDER BY p.created_at DESC, p.id LIMIT :limit OFFSET :offset")
        .params(params)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> toSummary(rs))
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM community_post p " + where)
        .params(params)
        .query(Long.class)
        .single();
    return new PageImpl<>(posts, pageable, total);
  }

  // 검색어가 글자로 든 글은 findPosts가 찾으므로 뺀다. 나머지 조건은 findPosts와 같다
  public List<PostSummaryResponse> findSimilar(BoardSpace space, UUID boardId, SearchQuery query, float[] embedding, UUID viewerId) {
    return jdbcClient.sql(SELECT_POST + SimilarPostSql.JOIN + where(" NOT" + SearchSql.matches("p.title", "p.content"))
            + " AND" + SimilarPostSql.CONDITION + SimilarPostSql.NEAREST)
        .params(filters(space, boardId, query, null, viewerId))
        .param("embedding", Arrays.toString(embedding))
        .query((rs, row) -> toSummary(rs))
        .list();
  }

  private static String where(String match) {
    return """
        WHERE (CAST(:boardId AS uuid) IS NULL OR p.board_id = :boardId)
          AND (CAST(:boardId AS uuid) IS NOT NULL OR CAST(:authorId AS uuid) IS NOT NULL OR p.board_id NOT IN (:serviceBoardIds))
          AND (CAST(:space AS text) IS NULL OR p.board_id IN (SELECT id FROM community_board WHERE space = :space))
          AND (CAST(:authorId AS uuid) IS NULL OR p.member_id = :authorId)
          AND """ + match + "AND " + CommunityVisibility.POST;
  }

  private static Map<String, Object> filters(BoardSpace space, UUID boardId, SearchQuery query, UUID authorId, UUID viewerId) {
    Map<String, Object> params = new HashMap<>();
    params.put("space", space == null ? null : space.name());
    params.put("boardId", boardId);
    params.put("serviceBoardIds", SERVICE_BOARD_IDS);
    params.put("authorId", authorId);
    params.put("patterns", query.patternArray());
    params.put("viewerId", viewerId);
    return params;
  }

  // 최근 7일 글 중 좋아요를 하나라도 받은 글. 장터와 같이 하기의 글은 뺀다. space와 excludeId는 비어 있으면 거르지 않는다
  public List<PostSummaryResponse> findPopular(BoardSpace space, UUID excludeId, UUID viewerId, int limit) {
    return jdbcClient.sql("SELECT * FROM (" + SELECT_POST + """
            WHERE p.created_at >= now() - INTERVAL '7 days'
              AND p.board_id NOT IN (:serviceBoardIds)
              AND (CAST(:space AS text) IS NULL OR b.space = :space)
              AND (CAST(:excludeId AS uuid) IS NULL OR p.id <> :excludeId)
              AND """ + CommunityVisibility.POST + """
            ) popular
            WHERE like_count > 0
            ORDER BY like_count DESC, comment_count DESC, created_at DESC LIMIT :limit""")
        .param("space", space == null ? null : space.name())
        .param("serviceBoardIds", SERVICE_BOARD_IDS)
        .param("excludeId", excludeId)
        .param("viewerId", viewerId)
        .param("limit", limit)
        .query((rs, row) -> toSummary(rs))
        .list();
  }

  public Page<PostSummaryResponse> findScraps(UUID viewerId, Pageable pageable) {
    String scraps = "JOIN community_post_scrap s ON s.post_id = p.id AND s.member_id = :viewerId WHERE " + CommunityVisibility.POST;
    List<PostSummaryResponse> posts = jdbcClient.sql(SELECT_POST + scraps + " ORDER BY s.created_at DESC, p.id LIMIT :limit OFFSET :offset")
        .param("viewerId", viewerId)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> toSummary(rs))
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM community_post p " + scraps)
        .param("viewerId", viewerId)
        .query(Long.class)
        .single();
    return new PageImpl<>(posts, pageable, total);
  }

  public Optional<PostDetailResponse> findPost(UUID postId, UUID viewerId) {
    return jdbcClient.sql("""
            SELECT d.*, (SELECT count(*) FROM community_post_scrap s WHERE s.post_id = d.id) AS scrap_count,
              EXISTS (SELECT 1 FROM community_post_scrap s WHERE s.post_id = d.id AND s.member_id = :viewerId) AS scrapped
            FROM (""" + SELECT_POST + "WHERE p.id = :postId AND " + CommunityVisibility.POST + ") d")
        .param("postId", postId)
        .param("viewerId", viewerId)
        .query((rs, row) -> new PostDetailResponse(
            rs.getObject("id", UUID.class), rs.getObject("board_id", UUID.class), rs.getString("board_name"),
            rs.getString("title"), rs.getString("content"), author(rs), display(rs),
            viewerId.equals(rs.getObject("member_id", UUID.class)), isLiked(postId, viewerId),
            rs.getInt("like_count"), rs.getInt("comment_count"), rs.getTimestamp("created_at").toInstant(),
            rs.getObject("author_profile_id", UUID.class), List.of(), rs.getBoolean("scrapped"), rs.getInt("scrap_count")))
        .optional();
  }

  public boolean isVisible(UUID postId, UUID viewerId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM community_post p WHERE p.id = :postId AND " + CommunityVisibility.POST + ")")
        .param("postId", postId)
        .param("viewerId", viewerId)
        .query(Boolean.class)
        .single();
  }

  public UUID create(UUID memberId, PostCreateRequest request) {
    return jdbcClient.sql("""
            INSERT INTO community_post (board_id, member_id, title, content, author_display)
            VALUES (:boardId, :memberId, :title, :content, :authorDisplay) RETURNING id""")
        .param("boardId", request.boardId())
        .param("memberId", memberId)
        .param("title", request.title().strip())
        .param("content", request.content().strip())
        .param("authorDisplay", request.authorDisplay().name())
        .query(UUID.class)
        .single();
  }

  // 내가 쓴 글이 아니면 고치지 않고 false를 돌려준다
  public boolean update(UUID postId, UUID memberId, PostUpdateRequest request) {
    return jdbcClient.sql("""
            UPDATE community_post SET board_id = :boardId, title = :title, content = :content
            WHERE id = :postId AND member_id = :memberId AND deleted_at IS NULL""")
        .param("boardId", request.boardId())
        .param("title", request.title().strip())
        .param("content", request.content().strip())
        .param("postId", postId)
        .param("memberId", memberId)
        .update() > 0;
  }

  public boolean delete(UUID postId, UUID memberId) {
    return jdbcClient.sql("UPDATE community_post SET deleted_at = now() WHERE id = :postId AND member_id = :memberId AND deleted_at IS NULL")
        .param("postId", postId)
        .param("memberId", memberId)
        .update() > 0;
  }

  public void like(UUID postId, UUID memberId) {
    jdbcClient.sql("INSERT INTO community_post_like (post_id, member_id) VALUES (:postId, :memberId) ON CONFLICT DO NOTHING")
        .param("postId", postId)
        .param("memberId", memberId)
        .update();
  }

  public void unlike(UUID postId, UUID memberId) {
    jdbcClient.sql("DELETE FROM community_post_like WHERE post_id = :postId AND member_id = :memberId")
        .param("postId", postId)
        .param("memberId", memberId)
        .update();
  }

  // 장터와 같이 하기의 글이면 스크랩하지 않고 false를 돌려준다
  public boolean scrap(UUID postId, UUID memberId) {
    boolean scrappable = jdbcClient.sql("SELECT board_id NOT IN (:serviceBoardIds) FROM community_post WHERE id = :postId")
        .param("serviceBoardIds", SERVICE_BOARD_IDS)
        .param("postId", postId)
        .query(Boolean.class)
        .single();
    if (scrappable) {
      jdbcClient.sql("INSERT INTO community_post_scrap (post_id, member_id) VALUES (:postId, :memberId) ON CONFLICT DO NOTHING")
          .param("postId", postId)
          .param("memberId", memberId)
          .update();
    }
    return scrappable;
  }

  public void unscrap(UUID postId, UUID memberId) {
    jdbcClient.sql("DELETE FROM community_post_scrap WHERE post_id = :postId AND member_id = :memberId")
        .param("postId", postId)
        .param("memberId", memberId)
        .update();
  }

  private boolean isLiked(UUID postId, UUID memberId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM community_post_like WHERE post_id = :postId AND member_id = :memberId)")
        .param("postId", postId)
        .param("memberId", memberId)
        .query(Boolean.class)
        .single();
  }

  private PostSummaryResponse toSummary(ResultSet rs) throws SQLException {
    String content = rs.getString("content").replaceAll("\\s+", " ");
    String preview = content.codePointCount(0, content.length()) <= PREVIEW_LENGTH
        ? content : content.substring(0, content.offsetByCodePoints(0, PREVIEW_LENGTH));
    return new PostSummaryResponse(rs.getObject("id", UUID.class), rs.getObject("board_id", UUID.class), rs.getString("board_name"), rs.getString("title"),
        preview, author(rs), rs.getInt("like_count"), rs.getInt("comment_count"), rs.getInt("file_count"),
        rs.getObject("image_id", UUID.class), rs.getTimestamp("created_at").toInstant());
  }

  private String author(ResultSet rs) throws SQLException {
    return display(rs).label(rs.getString("student_id"), rs.getString("major"), rs.getString("member_name"), null);
  }

  private AuthorDisplay display(ResultSet rs) throws SQLException {
    return AuthorDisplay.valueOf(rs.getString("author_display"));
  }
}
