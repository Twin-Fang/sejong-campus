package com.twinfang.sejongcampus.chat.infrastructure.repository;

import com.twinfang.sejongcampus.chat.application.dto.response.ReportedMessageContextResponse.Sender;
import com.twinfang.sejongcampus.chat.application.dto.response.ReportedMessageResponse;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Report;
import com.twinfang.sejongcampus.community.core.ReportReason;
import com.twinfang.sejongcampus.community.infrastructure.repository.ReportedAuthorSql;
import com.twinfang.sejongcampus.community.infrastructure.repository.ReporterSql;
import com.twinfang.sejongcampus.emoticon.application.dto.response.SentEmoticonResponse;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 관리자가 보는 채팅 신고. 신고된 메시지와 그 앞뒤만 읽는다 */
@Repository
@RequiredArgsConstructor
public class ChatReportRepository {

  // 신고를 메시지마다 묶는다. 처리 전인 신고가 하나라도 있으면 처리 전이다
  private static final String FROM_REPORTED = """
      FROM (
        SELECT message_id, bool_or(handled_at IS NULL) AS open, max(created_at) AS reported_at,
          max(handled_at) AS handled_at, (array_agg(handled_by ORDER BY handled_at DESC NULLS LAST))[1] AS handled_by
        FROM chat_report GROUP BY message_id
      ) t
      """;

  private final JdbcClient jdbcClient;

  /** 신고된 메시지. 보낸 학생이 탈퇴했으면 studentId는 null이다 */
  public record Reported(UUID id, String title, String studentId) {
  }

  public record Nearby(UUID id, Sender sender, String content, Instant createdAt) {
  }

  public Page<ReportedMessageResponse> find(boolean open, Pageable pageable) {
    List<ReportedMessageResponse> messages = jdbcClient.sql("""
            SELECT c.id, c.room_id, r.kind, r.target_id, r.title, c.content, c.hidden, c.created_at, c.emoticon_id, c.shared_type, c.shared_id, p.author_display, t.handled_at, t.handled_by,
            """ + ReportedAuthorSql.COLUMNS + FROM_REPORTED + """
            JOIN chat_message c ON c.id = t.message_id JOIN chat_room r ON r.id = c.room_id
            LEFT JOIN chat_participant p ON p.id = c.sender_id LEFT JOIN member m ON m.id = p.member_id
            """ + ReportedAuthorSql.JOIN_SUSPENSION + """
            WHERE t.open = :open
            ORDER BY CASE WHEN t.open THEN t.reported_at ELSE t.handled_at END DESC, c.id
            LIMIT :limit OFFSET :offset""")
        .param("open", open)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> toResponse(rs))
        .list();
    long total = jdbcClient.sql("SELECT count(*) " + FROM_REPORTED + "WHERE t.open = :open")
        .param("open", open)
        .query(Long.class)
        .single();
    return new PageImpl<>(messages, pageable, total);
  }

  public Map<UUID, List<Report>> findReports(Collection<UUID> messageIds) {
    if (messageIds.isEmpty()) {
      return Map.of();
    }
    return jdbcClient.sql("""
            SELECT t.message_id, t.reason, t.detail, t.created_at,
            """ + ReporterSql.COLUMNS + "FROM chat_report t" + ReporterSql.JOIN + """
            WHERE t.message_id IN (:messageIds) ORDER BY t.created_at DESC, t.id""")
        .param("messageIds", messageIds)
        .query((rs, row) -> Map.entry(rs.getObject("message_id", UUID.class),
            new Report(ReportReason.valueOf(rs.getString("reason")), rs.getString("detail"), rs.getTimestamp("created_at").toInstant(),
                ReporterSql.read(rs))))
        .list()
        .stream()
        .collect(Collectors.groupingBy(Map.Entry::getKey, Collectors.mapping(Map.Entry::getValue, Collectors.toList())));
  }

  /** 신고되지 않은 메시지는 찾지 않는다 */
  public Optional<Reported> findReported(UUID messageId) {
    return jdbcClient.sql("""
            SELECT c.id, r.title, m.student_id FROM chat_message c JOIN chat_room r ON r.id = c.room_id
            LEFT JOIN chat_participant p ON p.id = c.sender_id LEFT JOIN member m ON m.id = p.member_id
            WHERE c.id = :messageId AND EXISTS (SELECT 1 FROM chat_report t WHERE t.message_id = c.id)""")
        .param("messageId", messageId)
        .query(Reported.class)
        .optional();
  }

  /** 가까운 것부터 준다. 들어옴, 나감 안내에는 이름이 있어 학생이 쓴 메시지만 준다 */
  public List<Nearby> findNearby(UUID messageId, boolean before, int limit) {
    return jdbcClient.sql("""
            SELECT n.id, CASE WHEN n.admin_name IS NOT NULL THEN 'OTHER' WHEN n.sender_id IS NULL THEN 'WITHDRAWN' WHEN n.sender_id = c.sender_id THEN 'REPORTED' ELSE 'OTHER' END AS sender,
              n.content, n.created_at
            FROM chat_message c JOIN chat_message n ON n.room_id = c.room_id AND n.type = 'MESSAGE'
            WHERE c.id = :messageId AND n.seq\s""" + (before ? "< c.seq ORDER BY n.seq DESC" : "> c.seq ORDER BY n.seq") + " LIMIT :limit")
        .param("messageId", messageId)
        .param("limit", limit)
        .query(Nearby.class)
        .list();
  }

  public void setHidden(UUID messageId, boolean hidden) {
    jdbcClient.sql("UPDATE chat_message SET hidden = :hidden WHERE id = :messageId")
        .param("hidden", hidden)
        .param("messageId", messageId)
        .update();
  }

  public void handle(UUID messageId, String adminName) {
    jdbcClient.sql("UPDATE chat_report SET handled_at = now(), handled_by = :adminName WHERE handled_at IS NULL AND message_id = :messageId")
        .param("adminName", adminName)
        .param("messageId", messageId)
        .update();
  }

  private ReportedMessageResponse toResponse(ResultSet rs) throws SQLException {
    Timestamp handledAt = rs.getTimestamp("handled_at");
    return new ReportedMessageResponse(rs.getObject("id", UUID.class), rs.getObject("room_id", UUID.class),
        ChatRoomKind.valueOf(rs.getString("kind")), rs.getObject("target_id", UUID.class), rs.getString("title"), rs.getString("content"), rs.getBoolean("hidden"),
        rs.getTimestamp("created_at").toInstant(), rs.getObject("author_id") == null ? null : ReportedAuthorSql.read(rs), List.of(),
        handledAt == null ? null : handledAt.toInstant(), rs.getString("handled_by"), List.of(),
        Optional.ofNullable(rs.getObject("emoticon_id", UUID.class)).map(SentEmoticonResponse::ofId).orElse(null), ChatSql.adminShare(rs));
  }
}
