package com.twinfang.sejongcampus.chat.infrastructure.repository;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatGameResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessageResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatPinResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatQuizResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatReplyResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatShareResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatStoryResponse;
import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.chat.core.ChatShareType;
import com.twinfang.sejongcampus.community.core.ReportReason;
import com.twinfang.sejongcampus.emoticon.application.dto.response.SentEmoticonResponse;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;
import tools.jackson.databind.json.JsonMapper;

/** 메시지를 읽고 쓰는 곳. 관리자가 보고 숨기는 것은 AdminChatRepository와 ChatReportRepository에 있다 */
@Repository
@RequiredArgsConstructor
public class ChatMessageRepository {

  private static final String COLUMNS = """
      SELECT s.id, s.room_id, s.seq, s.type, s.sender_id, s.content, s.hidden, s.client_message_id, s.created_at,
        s.reply_to_id, s.story_reply, s.story_id, s.emoticon_id, s.game, s.quiz, s.shared_type, s.shared_id, s.admin_name IS NOT NULL AS official,
        p.author_display, m.student_id, m.major, m.name AS member_name,
      """ + ChatSql.AVATAR + " ";
  private static final String JOIN_SENDER = """
      LEFT JOIN chat_participant p ON p.id = s.sender_id LEFT JOIN member m ON m.id = p.member_id
      """;
  // me가 볼 수 있는 메시지. 들어오기 전의 것과 차단한 사람의 것은 뺀다. 관리자가 숨긴 것은 내용 없이 준다
  private static final String VISIBLE = "s.seq > me.joined_seq AND NOT " + ChatSql.BLOCKED;
  private static final String FROM_MINE = """
      FROM chat_participant me JOIN chat_message s ON s.room_id = me.room_id
      """ + JOIN_SENDER + "WHERE me.room_id = :roomId AND me.member_id = :memberId AND me.left_at IS NULL AND ";
  private static final String FROM_VISIBLE = FROM_MINE + VISIBLE;
  // 고정한 메시지는 들어오기 전의 것이라도 보여 준다
  private static final String PINNED = "s.id = (SELECT pinned_message_id FROM chat_room WHERE id = me.room_id)";

  private static final String OFFICIAL_NAME = "세종캠퍼스";

  private final JdbcClient jdbcClient;
  private final JsonMapper jsonMapper;

  /** 메시지를 받을 참여자. pushable은 숨긴 메시지가 아니고 알림을 끄지 않았고 아직 읽지 않은 다른 사람인지다 */
  public record Receiver(UUID memberId, boolean pushable) {
  }

  // 번호를 올린 줄이 커밋할 때까지 잠겨 있어, 번호가 겹치거나 비지 않고 작은 번호가 먼저 보인다
  public UUID append(UUID roomId, UUID senderId, ChatMessageType type, String content, UUID clientMessageId) {
    return jdbcClient.sql("""
            WITH room AS (
              UPDATE chat_room SET last_seq = last_seq + 1, last_message_at = clock_timestamp() WHERE id = :roomId RETURNING last_seq
            )
            INSERT INTO chat_message (room_id, seq, sender_id, type, content, client_message_id, created_at)
            SELECT :roomId, last_seq, CAST(:senderId AS uuid), :type, :content, CAST(:clientMessageId AS uuid), clock_timestamp() FROM room
            RETURNING id""")
        .param("roomId", roomId)
        .param("senderId", senderId)
        .param("type", type.name())
        .param("content", content)
        .param("clientMessageId", clientMessageId)
        .query(UUID.class)
        .single();
  }

  public void linkReply(UUID id, UUID replyToId) {
    jdbcClient.sql("UPDATE chat_message SET reply_to_id = :replyToId WHERE id = :id").param("replyToId", replyToId).param("id", id).update();
  }

  public void linkEmoticon(UUID id, UUID emoticonId) {
    jdbcClient.sql("UPDATE chat_message SET emoticon_id = :emoticonId WHERE id = :id").param("emoticonId", emoticonId).param("id", id).update();
  }

  public void linkGame(UUID id, ChatGameResponse game) {
    jdbcClient.sql("UPDATE chat_message SET game = CAST(:game AS jsonb) WHERE id = :id").param("game", jsonMapper.writeValueAsString(game)).param("id", id)
        .update();
  }

  public void linkQuiz(UUID id, ChatQuizResponse quiz) {
    jdbcClient.sql("UPDATE chat_message SET quiz = CAST(:quiz AS jsonb) WHERE id = :id").param("quiz", jsonMapper.writeValueAsString(quiz)).param("id", id)
        .update();
  }

  public void linkStory(UUID id, UUID storyId) {
    jdbcClient.sql("UPDATE chat_message SET story_reply = TRUE, story_id = :storyId WHERE id = :id").param("storyId", storyId).param("id", id).update();
  }

  public void linkShare(UUID id, ChatShareType type, UUID targetId) {
    jdbcClient.sql("UPDATE chat_message SET shared_type = :type, shared_id = :targetId WHERE id = :id AND shared_id IS NULL")
        .param("type", type.name())
        .param("targetId", targetId)
        .param("id", id)
        .update();
  }

  public void markOfficial(UUID id, String adminName) {
    jdbcClient.sql("UPDATE chat_message SET admin_name = :adminName WHERE id = :id").param("adminName", adminName).param("id", id).update();
  }

  /** 이 메시지에 한 답장 */
  public List<UUID> findReplies(UUID id) {
    return jdbcClient.sql("SELECT id FROM chat_message WHERE reply_to_id = :id ORDER BY seq").param("id", id).query(UUID.class).list();
  }

  /** 답장할 수 있고 답장 위에 내용을 보일 수 있는 메시지. 안내, 숨긴 것, 볼 수 없는 것은 뺀다 */
  public List<ChatMessageResponse> findRepliable(UUID memberId, Collection<UUID> ids) {
    return jdbcClient.sql(COLUMNS + "FROM chat_participant me JOIN chat_message s ON s.room_id = me.room_id " + JOIN_SENDER
            + "WHERE me.member_id = :memberId AND me.left_at IS NULL AND s.type = 'MESSAGE' AND NOT s.hidden AND s.id IN (:ids) AND " + VISIBLE)
        .param("memberId", memberId)
        .param("ids", ids)
        .query((rs, row) -> toMessage(rs))
        .list();
  }

  public Optional<UUID> findSent(UUID senderId, UUID clientMessageId) {
    return jdbcClient.sql("SELECT id FROM chat_message WHERE sender_id = :senderId AND client_message_id = :clientMessageId")
        .param("senderId", senderId)
        .param("clientMessageId", clientMessageId)
        .query(UUID.class)
        .optional();
  }

  public boolean existsOfficial(UUID roomId, UUID clientMessageId) {
    return jdbcClient.sql("""
            SELECT EXISTS (SELECT 1 FROM chat_message
              WHERE room_id = :roomId AND client_message_id = :clientMessageId AND admin_name IS NOT NULL)""")
        .param("roomId", roomId)
        .param("clientMessageId", clientMessageId)
        .query(Boolean.class)
        .single();
  }

  /** 누가 볼 수 있는지 가리지 않고 찾는다 */
  public ChatMessageResponse find(UUID id) {
    return jdbcClient.sql(COLUMNS + "FROM chat_message s " + JOIN_SENDER + "WHERE s.id = :id")
        .param("id", id)
        .query((rs, row) -> toMessage(rs))
        .single();
  }

  /** 숨긴 메시지는 사진을 보거나 신고할 수 없어 찾지 않는다 */
  public Optional<ChatMessageResponse> findVisible(UUID roomId, UUID memberId, UUID id) {
    return jdbcClient.sql(COLUMNS + FROM_MINE + "(s.seq > me.joined_seq OR " + PINNED + ") AND NOT " + ChatSql.BLOCKED + " AND NOT s.hidden AND s.id = :id")
        .param("roomId", roomId)
        .param("memberId", memberId)
        .param("id", id)
        .query((rs, row) -> toMessage(rs))
        .optional();
  }

  /** 고정한 공지. 차단한 사람의 메시지면 비어 있다 */
  public Optional<ChatPinResponse> findPin(UUID roomId, UUID memberId) {
    return jdbcClient.sql(COLUMNS + FROM_MINE + PINNED + " AND NOT s.hidden AND NOT " + ChatSql.BLOCKED)
        .param("roomId", roomId)
        .param("memberId", memberId)
        .query((rs, row) -> toMessage(rs))
        .optional()
        .map(message -> jdbcClient.sql("""
                SELECT r.pinned_at, p.author_display, m.student_id, m.major, m.name AS member_name
                FROM chat_room r LEFT JOIN chat_participant p ON p.id = r.pinned_by LEFT JOIN member m ON m.id = p.member_id WHERE r.id = :roomId""")
            .param("roomId", roomId)
            .query((rs, row) -> new ChatPinResponse(message, ChatSql.label(rs), rs.getTimestamp("pinned_at").toInstant()))
            .single());
  }

  /** afterSeq 다음 것부터 번호가 커지는 순서로 준다 */
  public List<ChatMessageResponse> findAfter(UUID roomId, UUID memberId, long afterSeq, int limit) {
    return findPage(roomId, memberId, " AND s.seq > :seq ORDER BY s.seq LIMIT :limit", afterSeq, limit);
  }

  /** beforeSeq 바로 앞부터 번호가 작아지는 순서로 준다 */
  public List<ChatMessageResponse> findBefore(UUID roomId, UUID memberId, long beforeSeq, int limit) {
    return findPage(roomId, memberId, " AND s.seq < :seq ORDER BY s.seq DESC LIMIT :limit", beforeSeq, limit);
  }

  /** 방마다 마지막 메시지 하나 */
  public List<ChatMessageResponse> findLast(UUID memberId, Collection<UUID> roomIds) {
    if (roomIds.isEmpty()) {
      return List.of();
    }
    return jdbcClient.sql("SELECT last.* FROM chat_participant me CROSS JOIN LATERAL (" + COLUMNS + "FROM chat_message s " + JOIN_SENDER
            + "WHERE s.room_id = me.room_id AND " + VISIBLE + " ORDER BY s.seq DESC LIMIT 1) last"
            + " WHERE me.member_id = :memberId AND me.room_id IN (:roomIds)")
        .param("memberId", memberId)
        .param("roomIds", roomIds)
        .query((rs, row) -> toMessage(rs))
        .list();
  }

  /** 방마다 안 읽은 수. 내가 쓴 것, 숨긴 것과 들어옴, 나감 안내는 세지 않는다 */
  public Map<UUID, Integer> countUnread(UUID memberId, Collection<UUID> roomIds, int max) {
    if (roomIds.isEmpty()) {
      return Map.of();
    }
    return jdbcClient.sql("SELECT me.room_id, (SELECT count(*) FROM (SELECT 1 FROM chat_message s " + JOIN_SENDER + """
            WHERE s.room_id = me.room_id AND s.seq > me.last_read_seq AND s.type = 'MESSAGE' AND NOT s.hidden AND s.sender_id IS DISTINCT FROM me.id AND
            """ + VISIBLE + """
             LIMIT :max) unread) AS unread_count
            FROM chat_participant me WHERE me.member_id = :memberId AND me.room_id IN (:roomIds)""")
        .param("max", max)
        .param("memberId", memberId)
        .param("roomIds", roomIds)
        .query((rs, row) -> Map.entry(rs.getObject("room_id", UUID.class), rs.getInt("unread_count")))
        .list()
        .stream()
        .collect(Collectors.toMap(Map.Entry::getKey, Map.Entry::getValue));
  }

  /** 지금 방에 있고 이 메시지를 볼 수 있는 사람. 연결을 유지한 채 이용이 정지된 학생은 뺀다 */
  public List<Receiver> findReceivers(UUID id) {
    return jdbcClient.sql("""
            SELECT me.member_id, NOT s.hidden AND NOT me.muted AND me.last_read_seq < s.seq AND s.sender_id IS DISTINCT FROM me.id AS pushable
            FROM chat_message s JOIN chat_participant me ON me.room_id = s.room_id AND me.left_at IS NULL
            JOIN member receiver ON receiver.id = me.member_id
            """ + JOIN_SENDER + "WHERE " + VISIBLE + " AND s.id = :id " + """
            AND NOT EXISTS (SELECT 1 FROM suspension x WHERE x.student_id = receiver.student_id AND x.scope = 'SERVICE'
              AND x.lifted_at IS NULL AND (x.ends_at IS NULL OR x.ends_at > now()))""")
        .param("id", id)
        .query(Receiver.class)
        .list();
  }

  public void report(UUID messageId, UUID memberId, ReportReason reason, String detail) {
    jdbcClient.sql("""
            INSERT INTO chat_report (message_id, member_id, reason, detail)
            VALUES (:messageId, :memberId, :reason, :detail) ON CONFLICT DO NOTHING""")
        .param("messageId", messageId)
        .param("memberId", memberId)
        .param("reason", reason.name())
        .param("detail", detail)
        .update();
  }

  private List<ChatMessageResponse> findPage(UUID roomId, UUID memberId, String range, long seq, int limit) {
    return jdbcClient.sql(COLUMNS + FROM_VISIBLE + range)
        .param("roomId", roomId)
        .param("memberId", memberId)
        .param("seq", seq)
        .param("limit", limit)
        .query((rs, row) -> toMessage(rs))
        .list();
  }

  private ChatMessageResponse toMessage(ResultSet rs) throws SQLException {
    ChatMessageType type = ChatMessageType.valueOf(rs.getBoolean("hidden") ? "HIDDEN" : rs.getString("type"));
    UUID senderId = rs.getObject("sender_id", UUID.class);
    boolean official = rs.getBoolean("official");
    String sender = official ? OFFICIAL_NAME : ChatSql.label(rs);
    String content = switch (type) {
      case MESSAGE -> rs.getString("content");
      // 학생이 한 일이면 이름을 저장하지 않고 보여 줄 때 붙인다
      case NOTICE -> senderId == null ? rs.getString("content") : sender + " 님이 " + rs.getString("content");
      case JOINED -> sender + " 님이 들어왔어요";
      case LEFT -> sender + " 님이 나갔어요";
      case HIDDEN -> "관리자가 숨긴 메시지예요";
    };
    boolean notice = type == ChatMessageType.NOTICE;
    UUID replyToId = rs.getObject("reply_to_id", UUID.class);
    boolean message = type == ChatMessageType.MESSAGE;
    UUID emoticonId = message ? rs.getObject("emoticon_id", UUID.class) : null;
    return new ChatMessageResponse(rs.getObject("room_id", UUID.class), rs.getObject("id", UUID.class), rs.getLong("seq"), type,
        notice ? null : senderId, notice ? null : sender, notice ? null : ChatSql.avatar(rs), notice ? null : ChatSql.photoUrl(rs), content, emoticonId == null ? content : "", List.of(), List.of(), rs.getObject("client_message_id", UUID.class),
        rs.getTimestamp("created_at").toInstant(), message && replyToId != null ? ChatReplyResponse.ofId(replyToId) : null,
        message && rs.getBoolean("story_reply") ? ChatStoryResponse.ofId(rs.getObject("story_id", UUID.class)) : null, official,
        emoticonId == null ? null : SentEmoticonResponse.ofId(emoticonId),
        message && rs.getString("game") != null ? jsonMapper.readValue(rs.getString("game"), ChatGameResponse.class) : null,
        message && rs.getString("quiz") != null ? jsonMapper.readValue(rs.getString("quiz"), ChatQuizResponse.class) : null,
        message && rs.getString("shared_type") != null
            ? ChatShareResponse.ofId(ChatShareType.valueOf(rs.getString("shared_type")), rs.getObject("shared_id", UUID.class)) : null, List.of(), null);
  }
}
