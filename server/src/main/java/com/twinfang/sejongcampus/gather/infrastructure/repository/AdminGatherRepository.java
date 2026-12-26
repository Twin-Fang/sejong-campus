package com.twinfang.sejongcampus.gather.infrastructure.repository;

import com.twinfang.sejongcampus.gather.application.dto.response.AdminGatherDetailResponse.Action;
import com.twinfang.sejongcampus.gather.application.dto.response.AdminGatherDetailResponse.Participant;
import com.twinfang.sejongcampus.gather.application.dto.response.AdminGatherDetailResponse.Removal;
import com.twinfang.sejongcampus.gather.application.dto.response.AdminGatherItemResponse;
import com.twinfang.sejongcampus.gather.core.GatherType;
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

/** 관리자가 보는 모든 모집 글. 학생에게 숨긴 글, 같은 분반에게만 보이는 글, 학생이 지운 글도 가리지 않는다 */
@Repository
@RequiredArgsConstructor
public class AdminGatherRepository {

  private static final String SELECT = GatherRepository.COLUMNS + """
      , p.hidden, p.deleted_at,
        (SELECT count(*) FROM community_report t WHERE t.post_id = p.id) AS report_count,
        (SELECT count(*) FROM community_report t WHERE t.post_id = p.id AND t.handled_at IS NULL) AS open_report_count
      """ + GatherRepository.FROM;
  // strpos는 빈 검색어를 모두 맞는 것으로 본다
  private static final String MATCHED = """
      WHERE (CAST(:type AS varchar) IS NULL OR g.type = :type)
        AND (CAST(:state AS varchar) IS NULL OR :state = CASE WHEN p.deleted_at IS NOT NULL THEN 'DELETED' WHEN p.hidden THEN 'HIDDEN' WHEN """
      + " " + GatherRepository.CLOSED + """
       THEN 'CLOSED' ELSE 'OPEN' END)
        AND (NOT :reportedOnly OR EXISTS (SELECT 1 FROM community_report t WHERE t.post_id = p.id AND t.handled_at IS NULL))
        AND (strpos(lower(p.title), lower(:query)) > 0 OR strpos(lower(p.content), lower(:query)) > 0
          OR strpos(m.student_id, :query) > 0 OR strpos(lower(m.name), lower(:query)) > 0)
      """;

  private final JdbcClient jdbcClient;

  /** type과 state가 비어 있으면 거르지 않는다. reportedOnly면 처리 전인 신고가 있는 글만 준다 */
  public Page<AdminGatherItemResponse> search(String query, GatherType type, AdminMarketState state, boolean reportedOnly, Pageable pageable) {
    Map<String, Object> params = new HashMap<>();
    params.put("query", query);
    params.put("type", type == null ? null : type.name());
    params.put("state", state == null ? null : state.name());
    params.put("reportedOnly", reportedOnly);
    List<AdminGatherItemResponse> items = jdbcClient.sql(SELECT + MATCHED + " ORDER BY " + GatherRepository.NEWEST + " LIMIT :limit OFFSET :offset")
        .params(params)
        .param("viewerId", null)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> toResponse(rs))
        .list();
    long total = jdbcClient.sql("SELECT count(*)" + GatherRepository.FROM + MATCHED).params(params).query(Long.class).single();
    return new PageImpl<>(items, pageable, total);
  }

  public Optional<AdminGatherItemResponse> findItem(UUID postId) {
    return jdbcClient.sql(SELECT + "WHERE g.post_id = :postId")
        .param("postId", postId)
        .param("viewerId", null)
        .query((rs, row) -> toResponse(rs))
        .optional();
  }

  public List<Participant> findParticipants(UUID postId) {
    return jdbcClient.sql("""
            SELECT m.id AS member_id, m.student_id, m.name, m.major, r.name AS role, a.message, a.selected, a.created_at AS joined_at
            FROM gathering_participant a JOIN member m ON m.id = a.member_id LEFT JOIN gathering_role r ON r.id = a.role_id
            WHERE a.post_id = :postId ORDER BY a.selected DESC, a.created_at, a.id""")
        .param("postId", postId)
        .query(Participant.class)
        .list();
  }

  public List<Removal> findRemovals(UUID postId) {
    return jdbcClient.sql("""
            SELECT m.id AS member_id, m.student_id, m.name, m.major, t.created_at AS removed_at, t.restored_at
            FROM gathering_removal t LEFT JOIN member m ON m.id = t.member_id WHERE t.post_id = :postId ORDER BY t.id DESC""")
        .param("postId", postId)
        .query(Removal.class)
        .list();
  }

  public List<Action> findActions(UUID postId) {
    return jdbcClient.sql("SELECT type, admin_name, created_at FROM admin_action WHERE target_id = :postId ORDER BY id DESC")
        .param("postId", postId)
        .query(Action.class)
        .list();
  }

  /** 처리 전인 신고가 있는 글의 수 */
  public long countReported() {
    return jdbcClient.sql("SELECT count(DISTINCT t.post_id) FROM community_report t JOIN gathering g ON g.post_id = t.post_id WHERE t.handled_at IS NULL")
        .query(Long.class)
        .single();
  }

  private AdminGatherItemResponse toResponse(ResultSet rs) throws SQLException {
    Timestamp deletedAt = rs.getTimestamp("deleted_at");
    return new AdminGatherItemResponse(GatherRepository.toSummary(rs), rs.getBoolean("hidden"), rs.getObject("member_id", UUID.class),
        rs.getString("student_id"), rs.getString("member_name"), rs.getString("major"), rs.getInt("report_count"), rs.getInt("open_report_count"),
        deletedAt == null ? null : deletedAt.toInstant());
  }
}
