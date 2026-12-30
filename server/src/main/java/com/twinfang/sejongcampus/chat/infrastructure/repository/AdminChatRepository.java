package com.twinfang.sejongcampus.chat.infrastructure.repository;

import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatMessagesResponse.Message;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatRoomDetailResponse.Participant;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatRoomDetailResponse.Post;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatRoomResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminMemberChatResponse;
import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.emoticon.application.dto.response.SentEmoticonResponse;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 관리자가 보는 모든 방과 대화. 학생에게 숨긴 것도 가리지 않는다 */
@Repository
@RequiredArgsConstructor
public class AdminChatRepository {

  private static final String SELECT_ROOM = """
      SELECT r.id, r.kind, r.target_id, r.title, r.created_at, CASE WHEN r.last_seq > 0 THEN r.last_message_at END AS last_message_at,
        (SELECT count(*) FROM chat_participant p WHERE p.room_id = r.id) AS member_count,
        (SELECT string_agg(first.label, ', ') FROM (
          SELECT m.student_id || ' ' || m.name AS label FROM chat_participant p JOIN member m ON m.id = p.member_id
          WHERE p.room_id = r.id ORDER BY p.created_at, p.id LIMIT 3) first) AS members
      FROM chat_room r
      """;
  // strpos는 빈 검색어를 모두 맞는 것으로 본다
  private static final String MATCHED = """
      WHERE (CAST(:kind AS varchar) IS NULL OR r.kind = :kind) AND (strpos(r.title, :query) > 0 OR EXISTS (
        SELECT 1 FROM chat_participant p JOIN member m ON m.id = p.member_id
        WHERE p.room_id = r.id AND (strpos(m.student_id, :query) > 0 OR strpos(m.name, :query) > 0)))
      """;

  private final JdbcClient jdbcClient;

  public Page<AdminChatRoomResponse> search(String query, ChatRoomKind kind, Pageable pageable) {
    String kindName = kind == null ? null : kind.name();
    List<AdminChatRoomResponse> rooms = jdbcClient.sql(SELECT_ROOM + MATCHED + "ORDER BY r.last_message_at DESC, r.id LIMIT :limit OFFSET :offset")
        .param("kind", kindName)
        .param("query", query)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(AdminChatRoomResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM chat_room r " + MATCHED)
        .param("kind", kindName)
        .param("query", query)
        .query(Long.class)
        .single();
    return new PageImpl<>(rooms, pageable, total);
  }

  public Optional<AdminChatRoomResponse> findRoom(UUID roomId) {
    return jdbcClient.sql(SELECT_ROOM + "WHERE r.id = :roomId").param("roomId", roomId).query(AdminChatRoomResponse.class).optional();
  }

  public Optional<ChatRoomKind> findKind(UUID roomId) {
    return jdbcClient.sql("SELECT kind FROM chat_room WHERE id = :roomId").param("roomId", roomId).query(ChatRoomKind.class).optional();
  }

  public Optional<ChatRoomKind> findKindOfMessage(UUID messageId) {
    return jdbcClient.sql("SELECT r.kind FROM chat_message s JOIN chat_room r ON r.id = s.room_id WHERE s.id = :messageId")
        .param("messageId", messageId)
        .query(ChatRoomKind.class)
        .optional();
  }

  /** 글 하나에 딸린 모든 방 */
  public List<AdminChatRoomResponse> findByTarget(UUID targetId) {
    return jdbcClient.sql(SELECT_ROOM + "WHERE r.target_id = :targetId ORDER BY r.last_message_at DESC, r.id")
        .param("targetId", targetId)
        .query(AdminChatRoomResponse.class)
        .list();
  }

  /** 장터 방이 딸린 글. 동아리 방에는 글이 없다 */
  public Optional<Post> findPost(UUID targetId) {
    return jdbcClient.sql("SELECT title, content, hidden, deleted_at FROM community_post WHERE id = :targetId")
        .param("targetId", targetId)
        .query(Post.class)
        .optional();
  }

  public List<Participant> findParticipants(UUID roomId) {
    return jdbcClient.sql("""
            SELECT m.id AS member_id, m.student_id, m.name, p.created_at AS joined_at, p.left_at
            FROM chat_participant p JOIN member m ON m.id = p.member_id WHERE p.room_id = :roomId ORDER BY p.created_at, p.id""")
        .param("roomId", roomId)
        .query(Participant.class)
        .list();
  }

  // 탈퇴하면 참여자 줄이 지워져서, 1:1 방은 사람이 모자란지로, 단체 방은 보낸 사람이 없는 메시지로 안다
  public boolean hasWithdrawn(UUID roomId) {
    return jdbcClient.sql("""
            SELECT (r.direct_key <> '' AND (SELECT count(*) FROM chat_participant p WHERE p.room_id = r.id) < 2)
              OR EXISTS (SELECT 1 FROM chat_message s WHERE s.room_id = r.id AND s.sender_id IS NULL AND s.type <> 'NOTICE' AND s.admin_name IS NULL)
            FROM chat_room r WHERE r.id = :roomId""")
        .param("roomId", roomId)
        .query(Boolean.class)
        .single();
  }

  /** beforeSeq 바로 앞부터 번호가 작아지는 순서로 준다 */
  public List<Message> findMessages(UUID roomId, long beforeSeq, int limit) {
    return jdbcClient.sql("""
            SELECT s.id, s.seq, s.type, s.content, s.hidden, s.created_at, s.admin_name, s.emoticon_id, s.shared_type, s.shared_id, m.id AS member_id, m.student_id, m.name
            FROM chat_message s LEFT JOIN chat_participant p ON p.id = s.sender_id LEFT JOIN member m ON m.id = p.member_id
            WHERE s.room_id = :roomId AND s.seq < :beforeSeq ORDER BY s.seq DESC LIMIT :limit""")
        .param("roomId", roomId)
        .param("beforeSeq", beforeSeq)
        .param("limit", limit)
        .query((rs, row) -> new Message(rs.getObject("id", UUID.class), rs.getLong("seq"), ChatMessageType.valueOf(rs.getString("type")),
            rs.getObject("member_id", UUID.class), rs.getString("student_id"), rs.getString("name"), rs.getString("content"),
            rs.getBoolean("hidden"), rs.getTimestamp("created_at").toInstant(), List.of(), rs.getString("admin_name"),
            Optional.ofNullable(rs.getObject("emoticon_id", UUID.class)).map(SentEmoticonResponse::ofId).orElse(null), ChatSql.adminShare(rs), List.of()))
        .list();
  }

  public Page<AdminMemberChatResponse> findByMember(UUID memberId, Pageable pageable) {
    List<AdminMemberChatResponse> rooms = jdbcClient.sql("""
            SELECT r.id AS room_id, r.kind, r.title, p.created_at AS joined_at, p.left_at, sent.message_count, sent.last_sent_at
            FROM chat_participant p JOIN chat_room r ON r.id = p.room_id
            CROSS JOIN LATERAL (SELECT count(*) AS message_count, max(s.created_at) AS last_sent_at
              FROM chat_message s WHERE s.sender_id = p.id AND s.type = 'MESSAGE') sent
            WHERE p.member_id = :memberId ORDER BY p.created_at DESC, p.id LIMIT :limit OFFSET :offset""")
        .param("memberId", memberId)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(AdminMemberChatResponse.class)
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM chat_participant WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query(Long.class)
        .single();
    return new PageImpl<>(rooms, pageable, total);
  }
}
