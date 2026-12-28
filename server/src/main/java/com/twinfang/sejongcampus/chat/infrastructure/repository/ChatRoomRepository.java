package com.twinfang.sejongcampus.chat.infrastructure.repository;

import com.twinfang.sejongcampus.chat.application.dto.response.ChatParticipantResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatRoomResponse;
import com.twinfang.sejongcampus.chat.core.ChatDomain;
import com.twinfang.sejongcampus.chat.core.ChatEntrant;
import com.twinfang.sejongcampus.chat.core.ChatGroup;
import com.twinfang.sejongcampus.chat.core.ChatMember;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Arrays;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 방과 참여자. 메시지는 ChatMessageRepository가 읽고 쓴다 */
@Repository
@RequiredArgsConstructor
public class ChatRoomRepository {

  private static final String SELECT_ROOM = """
      SELECT r.id, r.kind, r.target_id, r.title, r.closed_at IS NOT NULL AS closed, me.id AS my_participant_id, me.muted, me.last_read_seq,
        (SELECT count(*) FROM chat_participant c WHERE c.room_id = r.id AND c.left_at IS NULL) AS member_count,
        CASE WHEN r.direct_key = '' THEN (SELECT string_agg(shown.avatar || ' ' || coalesce(shown.photo_url, ''), ',') FROM (
          SELECT gm.avatar, gm.photo_url FROM chat_participant g JOIN member gm ON gm.id = g.member_id
          WHERE g.room_id = r.id AND g.left_at IS NULL AND g.id <> me.id AND g.author_display <> 'ANONYMOUS'
          ORDER BY g.created_at, g.id LIMIT 2) shown) END AS group_avatars,
        p.author_display, m.student_id, m.major, m.name AS member_name,
        CASE WHEN p.author_display = 'FULL' THEN p.member_id END AS peer_member_id, """ + ChatSql.AVATAR + """

      FROM chat_participant me
      JOIN chat_room r ON r.id = me.room_id
      LEFT JOIN chat_participant p ON r.direct_key <> '' AND p.room_id = r.id AND p.id <> me.id
      LEFT JOIN member m ON m.id = p.member_id
      WHERE me.member_id = :memberId AND me.left_at IS NULL
      """;

  private final JdbcClient jdbcClient;

  public record Participant(UUID id, ChatRoomKind kind, UUID targetId, boolean closed) {
  }

  /** 1:1 방의 상대. recalled는 나간 뒤에 내가 다시 말을 걸었는지, blocked는 어느 쪽이든 차단했는지다 */
  public record Peer(UUID id, boolean left, boolean recalled, boolean blocked) {
  }

  /** 같은 대상의 방이 있으면 그 방을 준다. 동시에 불러도 하나만 생긴다 */
  public UUID findOrCreate(ChatRoomKind kind, UUID targetId, String directKey, String title) {
    jdbcClient.sql("""
            INSERT INTO chat_room (kind, target_id, direct_key, title) VALUES (:kind, :targetId, :directKey, :title)
            ON CONFLICT (kind, target_id, direct_key) DO NOTHING""")
        .param("kind", kind.name())
        .param("targetId", targetId)
        .param("directKey", directKey)
        .param("title", title)
        .update();
    return findRoomId(kind, targetId, directKey).orElseThrow();
  }

  public Optional<UUID> findRoomId(ChatRoomKind kind, UUID targetId, String directKey) {
    return jdbcClient.sql("SELECT id FROM chat_room WHERE kind = :kind AND target_id = :targetId AND direct_key = :directKey")
        .param("kind", kind.name())
        .param("targetId", targetId)
        .param("directKey", directKey)
        .query(UUID.class)
        .optional();
  }

  /** 메시지가 있는 방. 여러 방을 차례로 잠가도 엇갈리지 않게 늘 같은 순서로 준다 */
  public List<UUID> findRoomIds(ChatRoomKind kind, UUID targetId) {
    return jdbcClient.sql("SELECT id FROM chat_room WHERE kind = :kind AND target_id = :targetId AND last_seq > 0 ORDER BY id")
        .param("kind", kind.name())
        .param("targetId", targetId)
        .query(UUID.class)
        .list();
  }

  /** 대상마다 하나인 단체 방의 지금 모습 */
  public List<ChatGroup> findGroups(ChatRoomKind kind, Collection<UUID> targetIds, UUID memberId) {
    return jdbcClient.sql("""
            SELECT r.target_id, r.id AS room_id, count(p.id) AS member_count, coalesce(bool_or(p.member_id = :memberId), FALSE) AS joined
            FROM chat_room r LEFT JOIN chat_participant p ON p.room_id = r.id AND p.left_at IS NULL
            WHERE r.kind = :kind AND r.target_id IN (:targetIds) GROUP BY r.id""")
        .param("memberId", memberId)
        .param("kind", kind.name())
        .param("targetIds", targetIds)
        .query(ChatGroup.class)
        .list();
  }

  public void rename(UUID roomId, String title) {
    jdbcClient.sql("UPDATE chat_room SET title = :title WHERE id = :roomId").param("title", title).param("roomId", roomId).update();
  }

  public void close(UUID roomId) {
    jdbcClient.sql("UPDATE chat_room SET closed_at = now() WHERE id = :roomId").param("roomId", roomId).update();
  }

  public boolean isClosed(UUID roomId) {
    return jdbcClient.sql("SELECT closed_at IS NOT NULL FROM chat_room WHERE id = :roomId").param("roomId", roomId).query(Boolean.class).single();
  }

  public void leaveAll(UUID roomId) {
    jdbcClient.sql("UPDATE chat_participant SET left_at = now() WHERE room_id = :roomId AND left_at IS NULL").param("roomId", roomId).update();
  }

  /** 보내기, 들어오기, 나가기가 한 방에서 겹치지 않게 트랜잭션이 끝날 때까지 잠근다. 방이 없으면 false다 */
  public boolean lock(UUID roomId) {
    return jdbcClient.sql("SELECT id FROM chat_room WHERE id = :roomId FOR UPDATE")
        .param("roomId", roomId)
        .query(UUID.class)
        .optional()
        .isPresent();
  }

  public Optional<Participant> findParticipant(UUID roomId, UUID memberId) {
    return jdbcClient.sql("""
            SELECT p.id, r.kind, r.target_id, r.closed_at IS NOT NULL AS closed FROM chat_participant p JOIN chat_room r ON r.id = p.room_id
            WHERE p.room_id = :roomId AND p.member_id = :memberId AND p.left_at IS NULL""")
        .param("roomId", roomId)
        .param("memberId", memberId)
        .query(Participant.class)
        .optional();
  }

  /** 들어온 적이 있는 회원 */
  public List<ChatMember> findMembers(UUID roomId) {
    return jdbcClient.sql("""
            SELECT member_id, left_at IS NOT NULL AS "left" FROM chat_participant WHERE room_id = :roomId""")
        .param("roomId", roomId)
        .query(ChatMember.class)
        .list();
  }

  /** 안 읽은 것이 있을 수 있는 방. 알림을 끈 방은 뺀다 */
  public List<UUID> findUnreadRoomIds(UUID memberId) {
    return jdbcClient.sql("""
            SELECT r.id FROM chat_participant me JOIN chat_room r ON r.id = me.room_id
            WHERE me.member_id = :memberId AND me.left_at IS NULL AND NOT me.muted AND r.last_seq > me.last_read_seq""")
        .param("memberId", memberId)
        .query(UUID.class)
        .list();
  }

  /** 이미 고정한 메시지면 false다 */
  public boolean pin(UUID roomId, UUID messageId, UUID participantId) {
    return jdbcClient.sql("""
            UPDATE chat_room SET pinned_message_id = :messageId, pinned_by = :participantId, pinned_at = now()
            WHERE id = :roomId AND pinned_message_id IS DISTINCT FROM :messageId""")
        .param("messageId", messageId)
        .param("participantId", participantId)
        .param("roomId", roomId)
        .update() > 0;
  }

  /** 고정한 메시지가 없으면 false다 */
  public boolean unpin(UUID roomId) {
    return jdbcClient.sql("""
            UPDATE chat_room SET pinned_message_id = NULL, pinned_by = NULL, pinned_at = NULL
            WHERE id = :roomId AND pinned_message_id IS NOT NULL""")
        .param("roomId", roomId)
        .update() > 0;
  }

  public boolean isPinned(UUID roomId, UUID messageId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM chat_room WHERE id = :roomId AND pinned_message_id = :messageId)")
        .param("roomId", roomId)
        .param("messageId", messageId)
        .query(Boolean.class)
        .single();
  }

  public int countParticipants(UUID roomId) {
    return jdbcClient.sql("SELECT count(*) FROM chat_participant WHERE room_id = :roomId AND left_at IS NULL")
        .param("roomId", roomId)
        .query(Integer.class)
        .single();
  }

  /** 나갔다가 다시 들어오면 나가기 전의 메시지는 보여 주지 않는다. 이름을 보여 주는 방식은 처음 들어올 때 것을 지킨다 */
  public UUID enter(UUID roomId, ChatEntrant entrant) {
    return jdbcClient.sql("""
            INSERT INTO chat_participant (room_id, member_id, author_display, joined_seq, last_read_seq)
            SELECT id, :memberId, :display, last_seq, last_seq FROM chat_room WHERE id = :roomId
            ON CONFLICT (room_id, member_id) DO UPDATE SET left_at = NULL, recalled = FALSE, joined_seq = excluded.joined_seq,
              last_read_seq = excluded.last_read_seq
            RETURNING id""")
        .param("memberId", entrant.memberId())
        .param("display", entrant.display().name())
        .param("roomId", roomId)
        .query(UUID.class)
        .single();
  }

  /** 상대로 불린 사람은 처음 한 번만 넣는다. 스스로 나간 사람을 다시 불러들이지 않는다 */
  public void enterFirstTime(UUID roomId, ChatEntrant entrant) {
    jdbcClient.sql("""
            INSERT INTO chat_participant (room_id, member_id, author_display) VALUES (:roomId, :memberId, :display)
            ON CONFLICT (room_id, member_id) DO NOTHING""")
        .param("roomId", roomId)
        .param("memberId", entrant.memberId())
        .param("display", entrant.display().name())
        .update();
  }

  public void recall(UUID participantId) {
    jdbcClient.sql("UPDATE chat_participant SET recalled = TRUE WHERE id = :id").param("id", participantId).update();
  }

  /** 다시 불린 상대가 들어온다. enter처럼 나가기 전의 메시지는 보여 주지 않는다 */
  public void reenter(UUID participantId) {
    jdbcClient.sql("""
            UPDATE chat_participant p SET left_at = NULL, recalled = FALSE, joined_seq = r.last_seq, last_read_seq = r.last_seq
            FROM chat_room r WHERE p.id = :id AND r.id = p.room_id""")
        .param("id", participantId)
        .update();
  }

  public void leave(UUID participantId) {
    jdbcClient.sql("UPDATE chat_participant SET left_at = now() WHERE id = :id").param("id", participantId).update();
  }

  /** 상대가 탈퇴했으면 비어 있다 */
  public Optional<Peer> findPeer(UUID participantId) {
    return jdbcClient.sql("""
            SELECT p.id, p.left_at IS NOT NULL AS "left", p.recalled, %s OR EXISTS (SELECT 1 FROM community_block k WHERE k.member_id = p.member_id
              AND k.blocked_member_id = me.member_id AND k.anonymous = (me.author_display = 'ANONYMOUS')) AS blocked
            FROM chat_participant me JOIN chat_participant p ON p.room_id = me.room_id AND p.id <> me.id
            WHERE me.id = :id""".formatted(ChatSql.BLOCKED))
        .param("id", participantId)
        .query(Peer.class)
        .optional();
  }

  /** 말을 걸려고 열기만 한 방은 첫 메시지가 올 때까지 목록에 보이지 않는다 */
  public Page<ChatRoomResponse> findRooms(UUID memberId, ChatDomain domain, Pageable pageable) {
    List<String> kinds = ChatRoomKind.of(domain).stream().map(ChatRoomKind::name).toList();
    List<ChatRoomResponse> rooms = jdbcClient.sql(SELECT_ROOM + """
            AND r.kind IN (:kinds) AND r.last_seq > me.joined_seq ORDER BY r.last_message_at DESC, r.id LIMIT :limit OFFSET :offset""")
        .param("memberId", memberId)
        .param("kinds", kinds)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> toRoom(rs))
        .list();
    long total = jdbcClient.sql("""
            SELECT count(*) FROM chat_participant me JOIN chat_room r ON r.id = me.room_id
            WHERE me.member_id = :memberId AND me.left_at IS NULL AND r.kind IN (:kinds) AND r.last_seq > me.joined_seq""")
        .param("memberId", memberId)
        .param("kinds", kinds)
        .query(Long.class)
        .single();
    return new PageImpl<>(rooms, pageable, total);
  }

  public Optional<ChatRoomResponse> findRoom(UUID roomId, UUID memberId) {
    return jdbcClient.sql(SELECT_ROOM + "AND r.id = :roomId")
        .param("memberId", memberId)
        .param("roomId", roomId)
        .query((rs, row) -> toRoom(rs))
        .optional();
  }

  /** open이면 다시 부른 상대도 준다. 화면은 상대가 있어야 메시지를 적게 한다. badges는 이름 옆에 붙일 회원마다의 표시다 */
  public List<ChatParticipantResponse> findParticipants(UUID roomId, UUID memberId, boolean open, Map<UUID, String> badges) {
    return jdbcClient.sql("""
            SELECT p.id, p.member_id, p.author_display, p.last_read_seq, m.student_id, m.major, m.name AS member_name, %s, %s AS blocked
            FROM chat_participant me JOIN chat_participant p ON p.room_id = me.room_id AND (p.left_at IS NULL OR (p.recalled AND :open))
            JOIN member m ON m.id = p.member_id
            WHERE me.room_id = :roomId AND me.member_id = :memberId ORDER BY p.created_at, p.joined_seq, p.id""".formatted(ChatSql.AVATAR, ChatSql.BLOCKED))
        .param("roomId", roomId)
        .param("memberId", memberId)
        .param("open", open)
        .query((rs, row) -> new ChatParticipantResponse(rs.getObject("id", UUID.class), ChatSql.label(rs), ChatSql.avatar(rs), ChatSql.photoUrl(rs),
            rs.getBoolean("blocked"), badges.get(rs.getObject("member_id", UUID.class)), rs.getLong("last_read_seq")))
        .list();
  }

  /** 이 방에 있었던 사람. 나간 사람도 찾는다 */
  public Optional<ChatEntrant> findEntrant(UUID roomId, UUID participantId) {
    return jdbcClient.sql("SELECT member_id, author_display FROM chat_participant WHERE id = :id AND room_id = :roomId")
        .param("id", participantId)
        .param("roomId", roomId)
        .query((rs, row) -> new ChatEntrant(rs.getObject("member_id", UUID.class), AuthorDisplay.valueOf(rs.getString("author_display"))))
        .optional();
  }

  /** 여러 기기의 요청이 늦게 와도 읽은 위치는 뒤로 가지 않는다. 바뀌었으면 새 위치를 준다 */
  public Optional<Long> read(UUID participantId, long seq) {
    return jdbcClient.sql("""
            UPDATE chat_participant p SET last_read_seq = least(:seq, r.last_seq) FROM chat_room r
            WHERE p.id = :id AND r.id = p.room_id AND p.last_read_seq < least(:seq, r.last_seq) RETURNING p.last_read_seq""")
        .param("seq", seq)
        .param("id", participantId)
        .query(Long.class)
        .optional();
  }

  public void updateMuted(UUID participantId, boolean muted) {
    jdbcClient.sql("UPDATE chat_participant SET muted = :muted WHERE id = :id")
        .param("muted", muted)
        .param("id", participantId)
        .update();
  }

  public String findTitle(UUID roomId) {
    return jdbcClient.sql("SELECT title FROM chat_room WHERE id = :roomId").param("roomId", roomId).query(String.class).single();
  }

  private ChatRoomResponse toRoom(ResultSet rs) throws SQLException {
    ChatRoomKind kind = ChatRoomKind.valueOf(rs.getString("kind"));
    return new ChatRoomResponse(rs.getObject("id", UUID.class), kind, rs.getObject("target_id", UUID.class), rs.getString("title"),
        kind.isDirect() ? ChatSql.label(rs) : null, ChatSql.avatar(rs), ChatSql.photoUrl(rs), rs.getObject("peer_member_id", UUID.class), groupAvatars(rs), groupPhotoUrls(rs), null, rs.getInt("member_count"),
        rs.getObject("my_participant_id", UUID.class),
        rs.getBoolean("muted"), rs.getLong("last_read_seq"), 0, null, rs.getBoolean("closed"));
  }

  private List<Avatar> groupAvatars(ResultSet rs) throws SQLException {
    return groupFaces(rs).map(face -> Avatar.valueOf(face[0])).toList();
  }

  private List<String> groupPhotoUrls(ResultSet rs) throws SQLException {
    return groupFaces(rs).map(face -> face[1].isEmpty() ? null : face[1]).toList();
  }

  // 한 사람이 "캐릭터 사진주소"다. 사진이 없으면 주소가 비어 있다
  private Stream<String[]> groupFaces(ResultSet rs) throws SQLException {
    String faces = rs.getString("group_avatars");
    return faces == null ? Stream.empty() : Arrays.stream(faces.split(",")).map(face -> face.split(" ", -1));
  }
}
