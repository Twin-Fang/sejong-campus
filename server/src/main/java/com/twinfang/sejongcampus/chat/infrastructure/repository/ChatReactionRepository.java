package com.twinfang.sejongcampus.chat.infrastructure.repository;

import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatReactionResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.AdminChatReactionResponse.Reactor;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatReactionCountResponse;
import com.twinfang.sejongcampus.chat.application.dto.response.ChatReactorResponse;
import com.twinfang.sejongcampus.chat.core.ChatReactionType;
import java.util.Collection;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 메시지의 공감. 누구의 메시지에 할 수 있는지는 ChatReactionService가 확인한다 */
@Repository
@RequiredArgsConstructor
public class ChatReactionRepository {

  private final JdbcClient jdbcClient;

  /** 한 메시지의 공감을 한 사람이 보는 대로 센 것. mine은 내가 한 것이 없으면 null이다 */
  public record Summary(List<ChatReactionCountResponse> counts, ChatReactionType mine) {

    public static final Summary EMPTY = new Summary(List.of(), null);
  }

  private record Row(UUID memberId, UUID messageId, ChatReactionType type, int count, boolean mine) {
  }

  /** 이미 같은 공감을 했으면 false다 */
  public boolean save(UUID messageId, UUID participantId, ChatReactionType type) {
    return jdbcClient.sql("""
            INSERT INTO chat_reaction (message_id, participant_id, type) VALUES (:messageId, :participantId, :type)
            ON CONFLICT (message_id, participant_id) DO UPDATE SET type = excluded.type, created_at = excluded.created_at
              WHERE chat_reaction.type <> excluded.type""")
        .param("messageId", messageId)
        .param("participantId", participantId)
        .param("type", type.name())
        .update() > 0;
  }

  /** 한 공감이 없으면 false다 */
  public boolean delete(UUID messageId, UUID participantId) {
    return jdbcClient.sql("DELETE FROM chat_reaction WHERE message_id = :messageId AND participant_id = :participantId")
        .param("messageId", messageId)
        .param("participantId", participantId)
        .update() > 0;
  }

  public long nextVersion() {
    return jdbcClient.sql("SELECT nextval('chat_reaction_version')").query(Long.class).single();
  }

  /** 한 사람이 보는 메시지마다의 공감. 공감이 없는 메시지는 빠진다 */
  public Map<UUID, Summary> findByMessages(UUID memberId, Collection<UUID> messageIds) {
    return messageIds.isEmpty() ? Map.of() : count(List.of(memberId), messageIds).stream()
        .collect(Collectors.groupingBy(Row::messageId, Collectors.collectingAndThen(Collectors.toList(), this::summarize)));
  }

  /** 한 메시지의 공감을 보는 사람마다. 공감이 하나도 보이지 않는 사람은 빠진다 */
  public Map<UUID, Summary> findByViewers(UUID messageId, Collection<UUID> memberIds) {
    return memberIds.isEmpty() ? Map.of() : count(memberIds, List.of(messageId)).stream()
        .collect(Collectors.groupingBy(Row::memberId, Collectors.collectingAndThen(Collectors.toList(), this::summarize)));
  }

  /** 먼저 한 사람부터 준다 */
  public List<ChatReactorResponse> findReactors(UUID messageId, UUID memberId) {
    return jdbcClient.sql("""
            SELECT x.type, p.id, p.author_display, m.student_id, m.major, m.name AS member_name, %s
            FROM chat_reaction x JOIN chat_message s ON s.id = x.message_id AND NOT s.hidden
            JOIN chat_participant me ON me.room_id = s.room_id AND me.member_id = :memberId AND me.left_at IS NULL
            JOIN chat_participant p ON p.id = x.participant_id JOIN member m ON m.id = p.member_id
            WHERE x.message_id = :messageId AND NOT %s ORDER BY x.created_at, p.id""".formatted(ChatSql.AVATAR, ChatSql.BLOCKED))
        .param("memberId", memberId)
        .param("messageId", messageId)
        .query((rs, row) -> new ChatReactorResponse(rs.getObject("id", UUID.class), ChatSql.label(rs), ChatSql.avatar(rs), ChatSql.photoUrl(rs),
            ChatReactionType.valueOf(rs.getString("type"))))
        .list();
  }

  /** 관리자에게는 숨긴 메시지의 공감도 실명으로 준다 */
  public Map<UUID, List<AdminChatReactionResponse>> findForAdmin(Collection<UUID> messageIds) {
    if (messageIds.isEmpty()) {
      return Map.of();
    }
    record Reacted(UUID messageId, ChatReactionType type, Reactor reactor) {
    }
    return jdbcClient.sql("""
            SELECT x.message_id, x.type, m.id, m.student_id, m.name
            FROM chat_reaction x JOIN chat_participant p ON p.id = x.participant_id JOIN member m ON m.id = p.member_id
            WHERE x.message_id IN (:messageIds) ORDER BY x.created_at, p.id""")
        .param("messageIds", messageIds)
        .query((rs, row) -> new Reacted(rs.getObject("message_id", UUID.class), ChatReactionType.valueOf(rs.getString("type")),
            new Reactor(rs.getObject("id", UUID.class), rs.getString("student_id"), rs.getString("name"))))
        .list()
        .stream()
        .collect(Collectors.groupingBy(Reacted::messageId, Collectors.collectingAndThen(
            Collectors.groupingBy(Reacted::type, () -> new EnumMap<>(ChatReactionType.class), Collectors.mapping(Reacted::reactor, Collectors.toList())),
            byType -> byType.entrySet().stream()
                .map(entry -> new AdminChatReactionResponse(entry.getKey(), entry.getValue().size(), entry.getValue())).toList())));
  }

  // 내가 차단한 사람은 메시지가 보이지 않으므로 공감도 세지 않는다. 그래서 수가 보는 사람마다 다를 수 있다
  private List<Row> count(Collection<UUID> memberIds, Collection<UUID> messageIds) {
    return jdbcClient.sql("""
            SELECT me.member_id, x.message_id, x.type, count(*) AS count, bool_or(p.id = me.id) AS mine
            FROM chat_reaction x JOIN chat_message s ON s.id = x.message_id AND NOT s.hidden
            JOIN chat_participant me ON me.room_id = s.room_id AND me.left_at IS NULL
            JOIN chat_participant p ON p.id = x.participant_id
            WHERE x.message_id IN (:messageIds) AND me.member_id IN (:memberIds) AND NOT %s
            GROUP BY me.member_id, x.message_id, x.type""".formatted(ChatSql.BLOCKED))
        .param("messageIds", messageIds)
        .param("memberIds", memberIds)
        .query(Row.class)
        .list();
  }

  private Summary summarize(List<Row> rows) {
    return new Summary(rows.stream().sorted((a, b) -> a.type().compareTo(b.type())).map(row -> new ChatReactionCountResponse(row.type(), row.count())).toList(),
        rows.stream().filter(Row::mine).map(Row::type).findFirst().orElse(null));
  }
}
