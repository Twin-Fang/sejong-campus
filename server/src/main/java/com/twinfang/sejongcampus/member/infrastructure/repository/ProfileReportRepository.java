package com.twinfang.sejongcampus.member.infrastructure.repository;

import com.twinfang.sejongcampus.community.core.ReportReason;
import com.twinfang.sejongcampus.community.infrastructure.repository.ReporterSql;
import com.twinfang.sejongcampus.member.application.dto.response.ReportedProfileResponse.Report;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class ProfileReportRepository {

  // 신고를 프로필마다 묶는다. 처리 전인 신고가 하나라도 있으면 처리 전이다
  private static final String FROM_REPORTED = """
      FROM (
        SELECT reported_member_id, bool_or(handled_at IS NULL) AS open, max(created_at) AS reported_at,
          max(handled_at) AS handled_at, (array_agg(handled_by ORDER BY handled_at DESC NULLS LAST))[1] AS handled_by
        FROM profile_report GROUP BY reported_member_id
      ) t WHERE t.open = :open
      """;

  private final JdbcClient jdbcClient;

  public record ReportedMember(UUID memberId, Instant handledAt, String handledBy) {
  }

  // 프로필은 바뀔 수 있어서, 처리가 끝난 뒤에 같은 학생이 다시 신고하면 처리 전으로 되돌린다
  public void create(UUID reportedMemberId, UUID memberId, ReportReason reason, String detail) {
    jdbcClient.sql("""
            INSERT INTO profile_report (reported_member_id, member_id, reason, detail)
            VALUES (:reportedMemberId, :memberId, :reason, :detail)
            ON CONFLICT (reported_member_id, member_id) DO UPDATE
              SET reason = EXCLUDED.reason, detail = EXCLUDED.detail, created_at = now(), handled_at = NULL, handled_by = NULL
              WHERE profile_report.handled_at IS NOT NULL""")
        .param("reportedMemberId", reportedMemberId)
        .param("memberId", memberId)
        .param("reason", reason.name())
        .param("detail", detail)
        .update();
  }

  public Page<ReportedMember> find(boolean open, Pageable pageable) {
    List<ReportedMember> members = jdbcClient.sql("SELECT t.reported_member_id, t.handled_at, t.handled_by " + FROM_REPORTED + """
            ORDER BY CASE WHEN t.open THEN t.reported_at ELSE t.handled_at END DESC, t.reported_member_id
            LIMIT :limit OFFSET :offset""")
        .param("open", open)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> new ReportedMember(rs.getObject("reported_member_id", UUID.class),
            toInstant(rs.getTimestamp("handled_at")), rs.getString("handled_by")))
        .list();
    long total = jdbcClient.sql("SELECT count(*) " + FROM_REPORTED).param("open", open).query(Long.class).single();
    return new PageImpl<>(members, pageable, total);
  }

  public Map<UUID, List<Report>> findReports(List<UUID> reportedMemberIds) {
    if (reportedMemberIds.isEmpty()) {
      return Map.of();
    }
    return jdbcClient.sql("""
            SELECT t.reported_member_id, t.reason, t.detail, t.created_at,
            """ + ReporterSql.COLUMNS + "FROM profile_report t" + ReporterSql.JOIN + """
            WHERE t.reported_member_id IN (:reportedMemberIds) ORDER BY t.created_at DESC, t.id""")
        .param("reportedMemberIds", reportedMemberIds)
        .query((rs, row) -> Map.entry(rs.getObject("reported_member_id", UUID.class),
            new Report(ReportReason.valueOf(rs.getString("reason")), rs.getString("detail"), rs.getTimestamp("created_at").toInstant(),
                ReporterSql.read(rs))))
        .list()
        .stream()
        .collect(Collectors.groupingBy(Map.Entry::getKey, Collectors.mapping(Map.Entry::getValue, Collectors.toList())));
  }

  public boolean exists(UUID reportedMemberId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM profile_report WHERE reported_member_id = :reportedMemberId)")
        .param("reportedMemberId", reportedMemberId)
        .query(Boolean.class)
        .single();
  }

  public void handle(UUID reportedMemberId, String adminName) {
    jdbcClient.sql("""
            UPDATE profile_report SET handled_at = now(), handled_by = :adminName
            WHERE reported_member_id = :reportedMemberId AND handled_at IS NULL""")
        .param("adminName", adminName)
        .param("reportedMemberId", reportedMemberId)
        .update();
  }

  // 가려진 학생이 프로필을 고치면 관리자가 다시 확인하도록 처리 전으로 되돌린다
  public void reopenIfHidden(UUID reportedMemberId) {
    jdbcClient.sql("""
            UPDATE profile_report SET handled_at = NULL, handled_by = NULL
            WHERE reported_member_id = :reportedMemberId
              AND EXISTS (SELECT 1 FROM member WHERE id = :reportedMemberId AND profile_hidden)""")
        .param("reportedMemberId", reportedMemberId)
        .update();
  }

  private Instant toInstant(Timestamp timestamp) {
    return timestamp == null ? null : timestamp.toInstant();
  }
}
