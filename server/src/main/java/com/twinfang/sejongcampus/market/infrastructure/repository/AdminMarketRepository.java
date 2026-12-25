package com.twinfang.sejongcampus.market.infrastructure.repository;

import com.twinfang.sejongcampus.admin.application.dto.response.UsageResponse.FinishedMarketPosts;
import com.twinfang.sejongcampus.community.core.ReportReason;
import com.twinfang.sejongcampus.community.infrastructure.repository.ReporterSql;
import com.twinfang.sejongcampus.market.application.dto.response.AdminMarketDetailResponse.Participant;
import com.twinfang.sejongcampus.market.application.dto.response.AdminMarketDetailResponse.Report;
import com.twinfang.sejongcampus.market.application.dto.response.AdminMarketItemResponse;
import com.twinfang.sejongcampus.market.core.MarketType;
import com.twinfang.sejongcampus.market.core.AdminMarketState;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 관리자가 보는 모든 장터 글. 학생에게 숨긴 글과 학생이 지운 글도 가리지 않는다 */
@Repository
@RequiredArgsConstructor
public class AdminMarketRepository {

  private static final String SELECT = MarketItemRepository.COLUMNS + """
      , p.hidden, p.deleted_at,
        (SELECT count(*) FROM community_report t WHERE t.post_id = p.id) AS report_count,
        (SELECT count(*) FROM community_report t WHERE t.post_id = p.id AND t.handled_at IS NULL) AS open_report_count
      """ + MarketItemRepository.FROM;
  // strpos는 빈 검색어를 모두 맞는 것으로 본다
  private static final String MATCHED = """
      WHERE (CAST(:type AS varchar) IS NULL OR i.type = :type)
        AND (CAST(:state AS varchar) IS NULL OR :state = CASE WHEN p.deleted_at IS NOT NULL THEN 'DELETED' WHEN p.hidden THEN 'HIDDEN' WHEN """ + " " + MarketItemRepository.CLOSED + """
       THEN 'CLOSED' ELSE 'OPEN' END)
        AND (NOT :prohibitedOnly OR EXISTS (SELECT 1 FROM community_report t WHERE t.post_id = p.id AND t.reason = 'PROHIBITED_TRADE'))
        AND (strpos(lower(p.title), lower(:query)) > 0 OR strpos(lower(p.content), lower(:query)) > 0
          OR strpos(m.student_id, :query) > 0 OR strpos(lower(m.name), lower(:query)) > 0)
      """;

  private final JdbcClient jdbcClient;

  /** type과 state가 비어 있으면 거르지 않는다. prohibitedOnly면 처리한 것까지 금지된 거래로 신고된 글만 준다 */
  public Page<AdminMarketItemResponse> search(String query, MarketType type, AdminMarketState state, boolean prohibitedOnly, Pageable pageable) {
    Map<String, Object> params = new HashMap<>();
    params.put("query", query);
    params.put("type", type == null ? null : type.name());
    params.put("state", state == null ? null : state.name());
    params.put("prohibitedOnly", prohibitedOnly);
    List<AdminMarketItemResponse> items = jdbcClient.sql(SELECT + MATCHED + " ORDER BY " + MarketItemRepository.NEWEST + " LIMIT :limit OFFSET :offset")
        .params(params)
        .param("viewerId", null)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> toResponse(rs))
        .list();
    long total = jdbcClient.sql("SELECT count(*)" + MarketItemRepository.FROM + MATCHED).params(params).query(Long.class).single();
    return new PageImpl<>(items, pageable, total);
  }

  public Optional<AdminMarketItemResponse> findItem(UUID postId) {
    return jdbcClient.sql(SELECT + "WHERE i.post_id = :postId")
        .param("postId", postId)
        .param("viewerId", null)
        .query((rs, row) -> toResponse(rs))
        .optional();
  }

  /** 숨기거나 지우지 않은 글 가운데 지금 마감된 글을 종류마다 센다. 끝난 때를 남기지 않아 날짜로는 셀 수 없다 */
  public List<FinishedMarketPosts> countFinished() {
    return jdbcClient.sql("SELECT i.type, count(*) FILTER (WHERE " + MarketItemRepository.CLOSED + ") AS finished, count(*) AS total"
            + MarketItemRepository.FROM + "WHERE NOT p.hidden AND p.deleted_at IS NULL GROUP BY i.type")
        .query(FinishedMarketPosts.class)
        .list();
  }

  public String findContent(UUID postId) {
    return jdbcClient.sql("SELECT content FROM community_post WHERE id = :postId").param("postId", postId).query(String.class).single();
  }

  public List<Participant> findParticipants(UUID postId) {
    return jdbcClient.sql("""
            SELECT m.id AS member_id, m.student_id, m.name, m.major, a.selected, a.created_at AS joined_at
            FROM market_participant a JOIN member m ON m.id = a.member_id WHERE a.post_id = :postId ORDER BY a.created_at, a.id""")
        .param("postId", postId)
        .query(Participant.class)
        .list();
  }

  public List<Report> findReports(UUID postId) {
    return jdbcClient.sql("""
            SELECT t.reason, t.detail, t.created_at, t.handled_at, t.handled_by,
            """ + ReporterSql.COLUMNS + "FROM community_report t" + ReporterSql.JOIN + """
            WHERE t.post_id = :postId ORDER BY t.created_at DESC, t.id""")
        .param("postId", postId)
        .query((rs, row) -> {
          Timestamp handledAt = rs.getTimestamp("handled_at");
          return new Report(ReportReason.valueOf(rs.getString("reason")), rs.getString("detail"), rs.getTimestamp("created_at").toInstant(),
              handledAt == null ? null : handledAt.toInstant(), rs.getString("handled_by"), ReporterSql.read(rs));
        })
        .list();
  }

  private AdminMarketItemResponse toResponse(ResultSet rs) throws SQLException {
    Timestamp deletedAt = rs.getTimestamp("deleted_at");
    return new AdminMarketItemResponse(MarketItemRepository.toSummary(rs), rs.getBoolean("hidden"), rs.getObject("member_id", UUID.class),
        rs.getString("student_id"), rs.getString("member_name"), rs.getString("major"), rs.getInt("report_count"), rs.getInt("open_report_count"),
        deletedAt == null ? null : deletedAt.toInstant());
  }
}
