package com.twinfang.sejongcampus.support.infrastructure.repository;

import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.support.application.dto.response.AdminSupportRoomResponse;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 세종캠퍼스와 학생 한 명의 채팅방. 참여자와 대화는 채팅이 갖는다 */
@Repository
@RequiredArgsConstructor
public class SupportRoomRepository {

  private static final String JOIN_CHAT = "JOIN chat_room r ON r.kind = '" + ChatRoomKind.SUPPORT_GROUP + "' AND r.target_id = t.member_id ";
  private static final String UNREAD = """
      (SELECT count(*) FROM chat_message s
        WHERE s.room_id = r.id AND s.seq > t.admin_read_seq AND s.type = 'MESSAGE' AND s.admin_name IS NULL AND NOT s.hidden)
      """;
  private static final String JOIN_LAST = """
      LEFT JOIN LATERAL (SELECT s.content, s.admin_name IS NOT NULL AS official FROM chat_message s
        WHERE s.room_id = r.id AND s.type = 'MESSAGE' AND NOT s.hidden ORDER BY s.seq DESC LIMIT 1) last ON true
      """;
  private static final String SELECT = """
      SELECT m.id AS member_id, m.student_id, m.name, m.major, m.grade, m.avatar, m.photo_url, r.id AS chat_room_id, r.last_message_at,
        last.content AS last_message, last.official AS last_official, %s AS unread_count,
        EXISTS (SELECT 1 FROM chat_participant p WHERE p.room_id = r.id AND p.member_id = m.id AND p.left_at IS NOT NULL) AS "left"
      """.formatted(UNREAD);

  private final JdbcClient jdbcClient;

  public void create(UUID memberId) {
    jdbcClient.sql("INSERT INTO support_room (member_id) VALUES (:memberId) ON CONFLICT DO NOTHING").param("memberId", memberId).update();
  }

  /** unread면 새 답장이 있는 방만 준다 */
  public Page<AdminSupportRoomResponse> findAll(boolean unread, Pageable pageable) {
    String where = unread ? "WHERE " + UNREAD + " > 0 " : "";
    long total = jdbcClient.sql("SELECT count(*) FROM support_room t " + JOIN_CHAT + where).query(Long.class).single();
    return new PageImpl<>(jdbcClient.sql(SELECT + "FROM support_room t JOIN member m ON m.id = t.member_id " + JOIN_CHAT + JOIN_LAST + where
            + "ORDER BY r.last_message_at DESC, m.id LIMIT :limit OFFSET :offset")
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query(AdminSupportRoomResponse.class)
        .list(), pageable, total);
  }

  /** 아직 보낸 적이 없는 학생도 준다 */
  public Optional<AdminSupportRoomResponse> find(UUID memberId) {
    return jdbcClient.sql(SELECT + "FROM member m LEFT JOIN (support_room t " + JOIN_CHAT + ") ON t.member_id = m.id " + JOIN_LAST + "WHERE m.id = :memberId")
        .param("memberId", memberId)
        .query(AdminSupportRoomResponse.class)
        .optional();
  }

  /** 여러 관리자의 요청이 늦게 와도 읽은 위치는 뒤로 가지 않는다 */
  public void read(UUID memberId, long seq) {
    jdbcClient.sql("UPDATE support_room SET admin_read_seq = greatest(admin_read_seq, :seq) WHERE member_id = :memberId")
        .param("seq", seq)
        .param("memberId", memberId)
        .update();
  }

  public boolean hasMessage(UUID memberId, UUID messageId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM support_room t " + JOIN_CHAT
            + "JOIN chat_message s ON s.room_id = r.id WHERE t.member_id = :memberId AND s.id = :messageId)")
        .param("memberId", memberId)
        .param("messageId", messageId)
        .query(Boolean.class)
        .single();
  }

  public long countUnread() {
    return jdbcClient.sql("SELECT coalesce(sum(" + UNREAD + "), 0) FROM support_room t " + JOIN_CHAT).query(Long.class).single();
  }
}
