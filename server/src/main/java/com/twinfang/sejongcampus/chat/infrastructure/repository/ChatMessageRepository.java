package com.twinfang.sejongcampus.chat.infrastructure.repository;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatMessageResponse;
import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.community.core.ReportReason;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 메시지를 읽고 쓰는 곳. 관리자가 보고 숨기는 것은 AdminChatRepository와 ChatReportRepository에 있다 */
@Repository
@RequiredArgsConstructor
public class ChatMessageRepository {

  private static final String COLUMNS = """
      SELECT s.id, s.room_id, s.seq, s.type, s.sender_id, s.content, s.hidden, s.client_message_id, s.created_at,
        p.author_display, m.student_id, m.major, m.name AS member_name,
      """ + ChatSql.AVATAR + " ";
  private static final String JOIN_SENDER = """
      LEFT JOIN chat_participant p ON p.id = s.sender_id LEFT JOIN member m ON m.id = p.member_id
      """;
  // me가 볼 수 있는 메시지. 들어오기 전의 것과 차단한 사람의 것은 뺀다. 관리자가 숨긴 것은 내용 없이 준다
  private static final String VISIBLE = "s.seq > me.joined_seq AND NOT " + ChatSql.BLOCKED;
  private static final String FROM_VISIBLE = """
      FROM chat_participant me JOIN chat_message s ON s.room_id = me.room_id
      """ + JOIN_SENDER + "WHERE me.room_id = :roomId AND me.member_id = :memberId AND me.left_at IS NULL AND " + VISIBLE;

  private final JdbcClient jdbcClient;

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

  public Optional<UUID> findSent(UUID senderId, UUID clientMessageId) {
    return jdbcClient.sql("SELECT id FROM chat_message WHERE sender_id = :senderId AND client_message_id = :clientMessageId")
        .param("senderId", senderId)
        .param("clientMessageId", clientMessageId)
        .query(UUID.class)
        .optional();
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
    return jdbcClient.sql(COLUMNS + FROM_VISIBLE + " AND NOT s.hidden AND s.id = :id")
        .param("roomId", roomId)
        .param("memberId", memberId)
        .param("id", id)
        .query((rs, row) -> toMessage(rs))
        .optional();
  }

  /** afterSeq 다음 것부터 번호가 커지는 순서로 준다 */
  public List<ChatMessageResponse> findAfter(UUID roomId, UUID memberId, long afterSeq, int limit) {
    return findPage(roomId, memberId, " AND s.seq > :seq ORDER BY s.seq LIMIT :limit", afterSeq, limit);
  }

  /** beforeSeq 바로 앞부터 번호가 작아지는 순서로 준다 */
  public List<ChatMessageResponse> findBefore(UUID roomId, UUID memberId, long beforeSeq, int limit) {
    return findPage(roomId, memberId, " AND s.seq < :seq ORDER BY s.seq DESC LIMIT :limit", beforeSeq, limit);
  }

  public Map<UUID, ChatMessageResponse> findLast(UUID memberId, Collection<UUID> roomIds) {
    if (roomIds.isEmpty()) {
      return Map.of();
    }
    return jdbcClient.sql("SELECT last.* FROM chat_participant me CROSS JOIN LATERAL (" + COLUMNS + "FROM chat_message s " + JOIN_SENDER
            + "WHERE s.room_id = me.room_id AND " + VISIBLE + " ORDER BY s.seq DESC LIMIT 1) last"
            + " WHERE me.member_id = :memberId AND me.room_id IN (:roomIds)")
        .param("memberId", memberId)
        .param("roomIds", roomIds)
        .query((rs, row) -> toMessage(rs))
        .list()
        .stream()
        .collect(Collectors.toMap(ChatMessageResponse::roomId, Function.identity()));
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
    String sender = type == ChatMessageType.NOTICE ? null : ChatSql.label(rs);
    String content = switch (type) {
      case MESSAGE, NOTICE -> rs.getString("content");
      case JOINED -> sender + " 님이 들어왔어요";
      case LEFT -> sender + " 님이 나갔어요";
      case HIDDEN -> "관리자가 숨긴 메시지예요";
    };
    return new ChatMessageResponse(rs.getObject("room_id", UUID.class), rs.getObject("id", UUID.class), rs.getLong("seq"), type,
        rs.getObject("sender_id", UUID.class), sender, ChatSql.avatar(rs), content, List.of(), rs.getObject("client_message_id", UUID.class),
        rs.getTimestamp("created_at").toInstant());
  }
}
