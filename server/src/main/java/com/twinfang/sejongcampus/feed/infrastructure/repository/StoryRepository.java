package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.feed.application.dto.response.FeedMemberResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryViewerResponse;
import com.twinfang.sejongcampus.feed.core.FeedAudience;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class StoryRepository {

  private final JdbcClient jdbcClient;

  /** friend는 올린 학생이 보는 학생의 친구인지다 */
  public record StoryRow(FeedMemberResponse author, boolean friend, StoryResponse story) {
  }

  /** 볼 수 있는 스토리를 오래된 것부터. authorId가 있으면 그 학생의 것만 준다 */
  public List<StoryRow> find(UUID viewerId, UUID authorId) {
    return jdbcClient.sql("SELECT s.id, s.content, s.audience, s.created_at, " + FeedMemberSql.COLUMNS + """
            , EXISTS (SELECT 1 FROM story_view v WHERE v.story_id = s.id AND v.member_id = :viewerId) AS seen,
              EXISTS (SELECT 1 FROM friendship f WHERE f.status = 'ACCEPTED' AND ((f.requester_id = :viewerId AND f.addressee_id = m.id)
                OR (f.addressee_id = :viewerId AND f.requester_id = m.id))) AS friend
            FROM story s JOIN member m ON m.id = s.member_id
            WHERE (CAST(:authorId AS uuid) IS NULL OR m.id = :authorId) AND
            """ + FeedVisibility.STORY + " ORDER BY s.created_at, s.id")
        .param("viewerId", viewerId)
        .param("authorId", authorId)
        .query((rs, row) -> toRow(rs, viewerId))
        .list();
  }

  /** 볼 수 있는 스토리와 그것을 올린 회원 */
  public Map<UUID, UUID> findVisibleAuthors(Collection<UUID> ids, UUID viewerId) {
    return jdbcClient.sql("SELECT s.id, m.id AS author_id FROM story s JOIN member m ON m.id = s.member_id WHERE s.id IN (:ids) AND " + FeedVisibility.STORY)
        .param("ids", ids)
        .param("viewerId", viewerId)
        .query((rs, row) -> Map.entry(rs.getObject("id", UUID.class), rs.getObject("author_id", UUID.class)))
        .list()
        .stream()
        .collect(Collectors.toMap(Map.Entry::getKey, Map.Entry::getValue));
  }

  public UUID create(UUID memberId, String content, FeedAudience audience) {
    return jdbcClient.sql("INSERT INTO story (member_id, content, audience) VALUES (:memberId, :content, :audience) RETURNING id")
        .param("memberId", memberId)
        .param("content", content)
        .param("audience", audience.name())
        .query(UUID.class)
        .single();
  }

  public void view(UUID id, UUID memberId) {
    jdbcClient.sql("INSERT INTO story_view (story_id, member_id) VALUES (:id, :memberId) ON CONFLICT DO NOTHING")
        .param("id", id)
        .param("memberId", memberId)
        .update();
  }

  /** 본 학생을 최근에 본 것부터. 그 뒤에 차단했거나 정지된 학생은 뺀다 */
  public List<StoryViewerResponse> findViewers(UUID id, UUID viewerId) {
    return jdbcClient.sql("SELECT v.created_at, " + FeedMemberSql.COLUMNS + " FROM story_view v JOIN member m ON m.id = v.member_id WHERE v.story_id = :id AND "
            + FeedVisibility.MEMBER + " ORDER BY v.created_at DESC, m.id")
        .param("id", id)
        .param("viewerId", viewerId)
        .query((rs, row) -> new StoryViewerResponse(FeedMemberSql.read(rs), rs.getTimestamp("created_at").toInstant()))
        .list();
  }

  /** 올린 지 이틀이 지난 스토리와, 스토리가 없어진 사진을 지운다. 처리하지 않은 신고가 있으면 남긴다 */
  public void deleteOld() {
    jdbcClient.sql("""
            DELETE FROM story s WHERE s.created_at < now() - INTERVAL '48 hours'
              AND NOT EXISTS (SELECT 1 FROM feed_report t WHERE t.story_id = s.id AND t.handled_at IS NULL)""").update();
    jdbcClient.sql("""
            UPDATE stored_file f SET kept = FALSE, deleted_at = coalesce(f.deleted_at, now())
            WHERE f.purpose = 'STORY_IMAGE' AND f.target_id IS NOT NULL AND f.purged_at IS NULL AND (f.kept OR f.deleted_at IS NULL)
              AND NOT EXISTS (SELECT 1 FROM story s WHERE s.id = f.target_id)""").update();
  }

  private StoryRow toRow(ResultSet rs, UUID viewerId) throws SQLException {
    FeedMemberResponse author = FeedMemberSql.read(rs);
    Instant createdAt = rs.getTimestamp("created_at").toInstant();
    boolean mine = author.memberId().equals(viewerId);
    return new StoryRow(author, rs.getBoolean("friend"), new StoryResponse(rs.getObject("id", UUID.class), null, rs.getString("content"),
        FeedAudience.valueOf(rs.getString("audience")), mine || rs.getBoolean("seen"), createdAt, createdAt.plus(StoryResponse.LIFETIME)));
  }
}
