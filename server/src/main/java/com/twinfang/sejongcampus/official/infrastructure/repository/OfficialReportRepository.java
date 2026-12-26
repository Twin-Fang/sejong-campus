package com.twinfang.sejongcampus.official.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.ReportedContentResponse.Report;
import com.twinfang.sejongcampus.community.core.ReportReason;
import com.twinfang.sejongcampus.community.infrastructure.repository.ReporterSql;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 계정 자체의 신고 */
@Repository
@RequiredArgsConstructor
public class OfficialReportRepository {

  private final JdbcClient jdbcClient;

  private record ReportCount(UUID accountId, long count) {
  }

  public void create(UUID accountId, UUID memberId, ReportReason reason, String detail) {
    jdbcClient.sql("INSERT INTO official_report (account_id, member_id, reason, detail) VALUES (:accountId, :memberId, :reason, :detail) ON CONFLICT DO NOTHING")
        .param("accountId", accountId).param("memberId", memberId).param("reason", reason.name()).param("detail", detail)
        .update();
  }

  /** 확인하기 전인 계정의 신고 */
  public List<Report> findOpen(UUID accountId) {
    return jdbcClient.sql("SELECT t.reason, t.detail, t.created_at, " + ReporterSql.COLUMNS + "FROM official_report t" + ReporterSql.JOIN
            + "WHERE t.account_id = :accountId AND t.handled_at IS NULL ORDER BY t.created_at DESC, t.id")
        .param("accountId", accountId)
        .query((rs, row) -> new Report(ReportReason.valueOf(rs.getString("reason")), rs.getString("detail"),
            rs.getTimestamp("created_at").toInstant(), ReporterSql.read(rs)))
        .list();
  }

  public long countOpen() {
    return jdbcClient.sql("SELECT count(DISTINCT account_id) FROM official_report WHERE handled_at IS NULL").query(Long.class).single();
  }

  /** 계정마다 확인하기 전인 신고. 계정의 신고와 올린 것의 신고를 더한다 */
  public Map<UUID, Long> countAll() {
    return jdbcClient.sql("""
            SELECT account_id, count(*) AS count FROM (
              SELECT account_id FROM official_report WHERE handled_at IS NULL
              UNION ALL
              SELECT coalesce(p.account_id, c.account_id, s.account_id) FROM feed_report t LEFT JOIN feed_post p ON p.id = t.post_id
                LEFT JOIN feed_comment c ON c.id = t.comment_id LEFT JOIN story s ON s.id = t.story_id WHERE t.handled_at IS NULL
            ) r WHERE account_id IS NOT NULL GROUP BY account_id""")
        .query(ReportCount.class).list().stream().collect(Collectors.toMap(ReportCount::accountId, ReportCount::count));
  }

  public boolean handle(UUID accountId, String adminName) {
    return jdbcClient.sql("UPDATE official_report SET handled_at = now(), handled_by = :adminName WHERE account_id = :accountId AND handled_at IS NULL")
        .param("accountId", accountId).param("adminName", adminName)
        .update() > 0;
  }
}
