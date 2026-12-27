package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.feed.application.dto.request.StoryStickerRequest;
import com.twinfang.sejongcampus.feed.application.dto.response.AdminStickerResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.AdminStickerResponse.Answer;
import com.twinfang.sejongcampus.feed.application.dto.response.AdminStickerResponse.Student;
import com.twinfang.sejongcampus.feed.application.dto.response.StickerAnswerResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryStickerResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.StoryStickerResponse.Mention;
import com.twinfang.sejongcampus.feed.core.StickerType;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.sql.Types;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 스토리에 얹은 스티커와 그 답. 스토리를 볼 수 있는지는 부르는 쪽이 먼저 확인한다 */
@Repository
@RequiredArgsConstructor
public class StoryStickerRepository {

  /** 숨기거나 지우지 않은 답 r */
  static final String ANSWER_SHOWN = "NOT r.hidden AND r.deleted_at IS NULL";
  /** 보는 학생에게 보이는 답 r과 답한 회원 m. 본 사람 목록처럼 서로 차단했거나 정지된 학생의 답은 뺀다 */
  static final String ANSWER = "(" + ANSWER_SHOWN + " AND " + FeedVisibility.MEMBER + ")";
  /** 언급한 회원 m. 올린 학생과 친구를 끊거나 보는 학생과 차단한 사이면 보이지 않는다 */
  private static final String MENTIONED = "(k.type <> 'MENTION' OR (" + FeedVisibility.MEMBER + """
       AND EXISTS (SELECT 1 FROM story s JOIN friendship f ON f.status = 'ACCEPTED' AND ((f.requester_id = s.member_id AND f.addressee_id = k.member_id)
         OR (f.addressee_id = s.member_id AND f.requester_id = k.member_id)) WHERE s.id = k.story_id)))""";

  private final JdbcClient jdbcClient;

  public record StickerRow(UUID storyId, StoryStickerResponse sticker) {
  }

  /** 한 스티커에서 같은 값을 고른 수. 공감과 질문은 value가 없다. mine이면 내 답이 들어 있다 */
  public record Tally(UUID stickerId, Integer value, int count, boolean mine) {
  }

  public void create(UUID storyId, List<StoryStickerRequest> stickers) {
    for (int i = 0; i < stickers.size(); i++) {
      StoryStickerRequest it = stickers.get(i);
      jdbcClient.sql("""
              INSERT INTO story_sticker (story_id, type, x, y, width, height, rotation, style, sort_order, member_id, text, url, emoji, options)
              VALUES (:storyId, :type, :x, :y, :width, :height, :rotation, :style, :sortOrder, :memberId, :text, :url, :emoji, :options)""")
          .param("storyId", storyId).param("type", it.type().name())
          .param("x", it.x()).param("y", it.y()).param("width", it.width()).param("height", it.height()).param("rotation", it.rotation())
          .param("style", it.style()).param("sortOrder", i)
          .param("memberId", it.memberId(), Types.OTHER).param("text", it.text()).param("url", it.url(), Types.VARCHAR).param("emoji", it.emoji(), Types.VARCHAR)
          .param("options", it.options().toArray(String[]::new))
          .update();
    }
  }

  /** 아래에 놓인 것부터. 답은 넣지 않는다 */
  public List<StickerRow> find(Collection<UUID> storyIds, UUID viewerId) {
    return storyIds.isEmpty() ? List.of() : jdbcClient.sql("SELECT k.*, m.name AS member_name, k.member_id = :viewerId AS me"
            + " FROM story_sticker k LEFT JOIN member m ON m.id = k.member_id WHERE k.story_id IN (:storyIds) AND " + MENTIONED + " ORDER BY k.story_id, k.sort_order")
        .param("storyIds", storyIds)
        .param("viewerId", viewerId)
        .query((rs, row) -> new StickerRow(rs.getObject("story_id", UUID.class), toSticker(rs)))
        .list();
  }

  public List<Tally> tally(Collection<UUID> stickerIds, UUID viewerId) {
    return stickerIds.isEmpty() ? List.of() : jdbcClient.sql("SELECT r.sticker_id, r.value, count(*) AS count, bool_or(m.id = :viewerId) AS mine"
            + " FROM story_sticker_answer r JOIN member m ON m.id = r.member_id WHERE r.sticker_id IN (:stickerIds) AND " + ANSWER + " GROUP BY r.sticker_id, r.value")
        .param("stickerIds", stickerIds)
        .param("viewerId", viewerId)
        .query(Tally.class)
        .list();
  }

  public List<UUID> findMentioned(UUID storyId) {
    return jdbcClient.sql("SELECT member_id FROM story_sticker WHERE story_id = :storyId AND member_id IS NOT NULL").param("storyId", storyId).query(UUID.class).list();
  }

  /** 언급된 학생이 자기 이름을 뺀다 */
  public boolean deleteMention(UUID storyId, UUID stickerId, UUID memberId) {
    return jdbcClient.sql("DELETE FROM story_sticker WHERE id = :id AND story_id = :storyId AND member_id = :memberId")
        .param("id", stickerId)
        .param("storyId", storyId)
        .param("memberId", memberId)
        .update() > 0;
  }

  /** 처음 한 답일 때만 true다. 이미 답했으면 값을 바꾼다 */
  public boolean vote(UUID stickerId, UUID memberId, Integer value) {
    return jdbcClient.sql("""
            INSERT INTO story_sticker_answer AS r (sticker_id, member_id, value) VALUES (:stickerId, :memberId, :value)
            ON CONFLICT (sticker_id, member_id) WHERE content = '' DO UPDATE SET value = excluded.value RETURNING r.xmax = 0""")
        .param("stickerId", stickerId)
        .param("memberId", memberId)
        .param("value", value, Types.SMALLINT)
        .query(Boolean.class)
        .single();
  }

  /** 이미 답했으면 그대로 두고 false다 */
  public boolean voteOnce(UUID stickerId, UUID memberId, Integer value) {
    return jdbcClient.sql("INSERT INTO story_sticker_answer (sticker_id, member_id, value) VALUES (:stickerId, :memberId, :value)"
            + " ON CONFLICT (sticker_id, member_id) WHERE content = '' DO NOTHING")
        .param("stickerId", stickerId)
        .param("memberId", memberId)
        .param("value", value)
        .update() > 0;
  }

  public void cancelVote(UUID stickerId, UUID memberId) {
    jdbcClient.sql("DELETE FROM story_sticker_answer WHERE sticker_id = :stickerId AND member_id = :memberId AND content = ''")
        .param("stickerId", stickerId)
        .param("memberId", memberId)
        .update();
  }

  /** 지운 답도 한 번으로 센다. limit번을 다 썼으면 저장하지 않고 false다 */
  public boolean write(UUID stickerId, UUID memberId, String content, int limit) {
    return jdbcClient.sql("INSERT INTO story_sticker_answer (sticker_id, member_id, content) SELECT :stickerId, :memberId, :content"
            + " WHERE (SELECT count(*) FROM story_sticker_answer WHERE sticker_id = :stickerId AND member_id = :memberId) < :limit")
        .param("stickerId", stickerId)
        .param("memberId", memberId)
        .param("content", content)
        .param("limit", limit)
        .update() > 0;
  }

  /** 최근에 답한 것부터 */
  public List<StickerAnswerResponse> findAnswers(UUID stickerId, UUID viewerId) {
    return jdbcClient.sql("SELECT r.id, r.value, r.content, r.created_at, " + FeedAuthorSql.MEMBER_COLUMNS
            + " FROM story_sticker_answer r JOIN member m ON m.id = r.member_id WHERE r.sticker_id = :stickerId AND " + ANSWER + " ORDER BY r.created_at DESC, r.id")
        .param("stickerId", stickerId)
        .param("viewerId", viewerId)
        .query((rs, row) -> new StickerAnswerResponse(rs.getObject("id", UUID.class), FeedAuthorSql.readMember(rs), rs.getObject("value", Integer.class),
            rs.getString("content"), rs.getTimestamp("created_at").toInstant()))
        .list();
  }

  /** 누가 볼 수 있는지 가리지 않고 찾는다. 답은 질문의 것만 준다 */
  public Map<UUID, List<AdminStickerResponse>> findForAdmin(Collection<UUID> storyIds) {
    if (storyIds.isEmpty()) {
      return Map.of();
    }
    Map<UUID, List<Answer>> answers = jdbcClient.sql("""
            SELECT r.*, m.student_id, m.name FROM story_sticker_answer r JOIN story_sticker k ON k.id = r.sticker_id JOIN member m ON m.id = r.member_id
            WHERE k.story_id IN (:storyIds) AND k.type = 'QUESTION' ORDER BY r.created_at, r.id""")
        .param("storyIds", storyIds)
        .query((rs, row) -> Map.entry(rs.getObject("sticker_id", UUID.class), toAdminAnswer(rs)))
        .list().stream().collect(Collectors.groupingBy(Map.Entry::getKey, Collectors.mapping(Map.Entry::getValue, Collectors.toList())));
    return jdbcClient.sql("SELECT k.*, m.student_id, m.name FROM story_sticker k LEFT JOIN member m ON m.id = k.member_id WHERE k.story_id IN (:storyIds) ORDER BY k.sort_order")
        .param("storyIds", storyIds)
        .query((rs, row) -> Map.entry(rs.getObject("story_id", UUID.class), toAdminSticker(rs)))
        .list().stream()
        .collect(Collectors.groupingBy(Map.Entry::getKey,
            Collectors.mapping(entry -> entry.getValue().withAnswers(answers.getOrDefault(entry.getValue().id(), List.of())), Collectors.toList())));
  }

  private StoryStickerResponse toSticker(ResultSet rs) throws SQLException {
    UUID memberId = rs.getObject("member_id", UUID.class);
    return new StoryStickerResponse(rs.getObject("id", UUID.class), StickerType.valueOf(rs.getString("type")), rs.getDouble("x"), rs.getDouble("y"),
        rs.getDouble("width"), rs.getDouble("height"), rs.getDouble("rotation"), rs.getInt("style"),
        memberId == null ? null : new Mention(memberId, rs.getString("member_name"), rs.getBoolean("me")),
        rs.getString("text"), rs.getString("url"), rs.getString("emoji"), readOptions(rs), false, null, null);
  }

  private AdminStickerResponse toAdminSticker(ResultSet rs) throws SQLException {
    return new AdminStickerResponse(rs.getObject("id", UUID.class), StickerType.valueOf(rs.getString("type")), rs.getString("text"), rs.getString("url"),
        rs.getString("emoji"), readOptions(rs), rs.getObject("member_id") == null ? null : toStudent(rs), List.of());
  }

  private Answer toAdminAnswer(ResultSet rs) throws SQLException {
    Timestamp deletedAt = rs.getTimestamp("deleted_at");
    return new Answer(rs.getObject("id", UUID.class), toStudent(rs), rs.getString("content"), rs.getBoolean("hidden"),
        deletedAt == null ? null : deletedAt.toInstant(), rs.getTimestamp("created_at").toInstant());
  }

  private Student toStudent(ResultSet rs) throws SQLException {
    return new Student(rs.getObject("member_id", UUID.class), rs.getString("student_id"), rs.getString("name"));
  }

  private List<String> readOptions(ResultSet rs) throws SQLException {
    return List.of((String[]) rs.getArray("options").getArray());
  }
}
