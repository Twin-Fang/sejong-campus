package com.twinfang.sejongcampus.labpost.infrastructure.repository;

import com.twinfang.sejongcampus.common.core.SearchQuery;
import com.twinfang.sejongcampus.common.infrastructure.repository.SearchSql;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityVisibility;
import com.twinfang.sejongcampus.community.infrastructure.repository.SimilarPostSql;
import com.twinfang.sejongcampus.labpost.application.dto.request.LabPostRequest;
import com.twinfang.sejongcampus.labpost.application.dto.response.LabPostSummaryResponse;
import com.twinfang.sejongcampus.labpost.core.LabPostType;
import com.twinfang.sejongcampus.labpost.core.LabTarget;
import com.twinfang.sejongcampus.labpost.core.RecruitState;
import com.twinfang.sejongcampus.professor.infrastructure.repository.ProfessorRepository.KeyedProfessor;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.Arrays;
import java.util.HashMap;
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

// 커뮤니티 글과 함께 읽어서 엔티티 없이 SQL로 읽고 쓴다
@Repository
@RequiredArgsConstructor
public class LabPostRepository {

  // 이 게시판은 마이그레이션이 만든다
  public static final UUID BOARD_ID = UUID.fromString("5e1f0a3c-7b24-4c1d-9a60-174000000001");

  // 목록의 표시와 "모집 중만" 거르기가 같은 기준을 쓴다. 마감일 당일은 모집 중이고, 마감일이 없으면 상시 모집이다
  private static final String STATE = """
      CASE WHEN l.type = 'PROMOTION' THEN NULL
        WHEN l.starts_on > CAST(now() AT TIME ZONE 'Asia/Seoul' AS date) THEN 'NOT_YET'
        WHEN l.ends_on < CAST(now() AT TIME ZONE 'Asia/Seoul' AS date) THEN 'CLOSED'
        ELSE 'OPEN' END""";
  private static final String FROM = " FROM lab_post l JOIN community_post p ON p.id = l.post_id JOIN member m ON m.id = p.member_id ";
  private static final String SELECT = "SELECT l.*, (" + STATE + """
      ) AS state, p.title, p.author_display, p.created_at, m.student_id, m.major, m.name AS member_name,
        EXISTS (SELECT 1 FROM professor f WHERE md5(f.source_url || ' ' || f.name) = l.professor_key) AS professor_listed,
        (SELECT count(*) FROM community_comment c WHERE c.post_id = p.id AND """ + CommunityVisibility.COMMENT + ") AS comment_count" + FROM;

  private static final String MATCHES = SearchSql.matches("p.title", "l.research_field", "l.professor_name", "l.department");

  private final JdbcClient jdbcClient;

  // savedProfessorKey는 교수가 목록에서 빠져도 있다
  public record Detail(LabPostSummaryResponse post, String applyMethod, String savedProfessorKey) {
  }

  // department, target, type, professorKey는 비어 있으면 거르지 않는다
  public record Filter(String department, LabTarget target, LabPostType type, String professorKey, boolean openOnly) {
  }

  // query가 비어 있으면 거르지 않는다
  public Page<LabPostSummaryResponse> findPosts(SearchQuery query, Filter filter, UUID viewerId, Pageable pageable) {
    String where = where(MATCHES);
    Map<String, Object> params = params(query, filter, viewerId);
    List<LabPostSummaryResponse> posts = jdbcClient.sql(SELECT + where + " ORDER BY p.created_at DESC, p.id LIMIT :limit OFFSET :offset")
        .params(params).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> toSummary(rs)).list();
    long total = jdbcClient.sql("SELECT count(*)" + FROM + where).params(params).query(Long.class).single();
    return new PageImpl<>(posts, pageable, total);
  }

  // 검색어가 글자로 든 글은 findPosts가 찾으므로 뺀다. 나머지 조건은 findPosts와 같다
  public List<LabPostSummaryResponse> findSimilar(SearchQuery query, Filter filter, float[] embedding, UUID viewerId) {
    return jdbcClient.sql(SELECT + SimilarPostSql.JOIN + where(" NOT" + MATCHES) + " AND" + SimilarPostSql.CONDITION + SimilarPostSql.NEAREST)
        .params(params(query, filter, viewerId)).param("embedding", Arrays.toString(embedding))
        .query((rs, row) -> toSummary(rs)).list();
  }

  private static String where(String match) {
    return "WHERE" + match + """
          AND (CAST(:department AS text) IS NULL OR :department = ANY (string_to_array(l.department, ', ')))
          AND (CAST(:target AS text) IS NULL OR :target = ANY (l.targets))
          AND (CAST(:type AS text) IS NULL OR l.type = :type)
          AND (CAST(:professorKey AS text) IS NULL OR l.professor_key = :professorKey)
          AND (NOT :openOnly OR""" + " " + STATE + " = 'OPEN') AND " + CommunityVisibility.POST;
  }

  private static Map<String, Object> params(SearchQuery query, Filter filter, UUID viewerId) {
    Map<String, Object> params = new HashMap<>();
    params.put("patterns", query.patternArray());
    params.put("department", filter.department());
    params.put("target", filter.target() == null ? null : filter.target().name());
    params.put("type", filter.type() == null ? null : filter.type().name());
    params.put("professorKey", filter.professorKey());
    params.put("openOnly", filter.openOnly());
    params.put("viewerId", viewerId);
    return params;
  }

  public Optional<Detail> findPost(UUID postId, UUID viewerId) {
    return jdbcClient.sql(SELECT + "WHERE l.post_id = :postId AND " + CommunityVisibility.POST)
        .param("postId", postId).param("viewerId", viewerId)
        .query((rs, row) -> new Detail(toSummary(rs), rs.getString("apply_method"), rs.getString("professor_key")))
        .optional();
  }

  public void create(UUID postId, KeyedProfessor professor, LabPostRequest request) {
    jdbcClient.sql("""
            INSERT INTO lab_post (post_id, type, professor_key, professor_name, department, research_field, targets,
              starts_on, ends_on, apply_method)
            VALUES (:postId, :type, :professorKey, :professorName, :department, :researchField, string_to_array(:targets, ','),
              CAST(:startsOn AS date), CAST(:endsOn AS date), :applyMethod)""")
        .param("postId", postId).param("professorKey", professor.id())
        .param("professorName", professor.name()).param("department", professor.department())
        .params(toParams(request))
        .update();
  }

  public void update(UUID postId, LabPostRequest request) {
    jdbcClient.sql("""
            UPDATE lab_post SET type = :type, research_field = :researchField, targets = string_to_array(:targets, ','),
              starts_on = CAST(:startsOn AS date), ends_on = CAST(:endsOn AS date), apply_method = :applyMethod
            WHERE post_id = :postId""")
        .param("postId", postId).params(toParams(request))
        .update();
  }

  public void updateProfessor(UUID postId, KeyedProfessor professor) {
    jdbcClient.sql("""
            UPDATE lab_post SET professor_key = :professorKey, professor_name = :professorName, department = :department
            WHERE post_id = :postId""")
        .param("postId", postId).param("professorKey", professor.id())
        .param("professorName", professor.name()).param("department", professor.department())
        .update();
  }

  private Map<String, Object> toParams(LabPostRequest request) {
    Map<String, Object> params = new HashMap<>();
    params.put("type", request.type().name());
    params.put("researchField", request.researchField().strip());
    params.put("targets", request.targets().stream().sorted().map(LabTarget::name).collect(Collectors.joining(",")));
    params.put("startsOn", request.startsOn());
    params.put("endsOn", request.endsOn());
    params.put("applyMethod", request.applyMethod().strip());
    return params;
  }

  private LabPostSummaryResponse toSummary(ResultSet rs) throws SQLException {
    String author = AuthorDisplay.valueOf(rs.getString("author_display"))
        .label(rs.getString("student_id"), rs.getString("major"), rs.getString("member_name"), null);
    String state = rs.getString("state");
    return new LabPostSummaryResponse(rs.getObject("post_id", UUID.class), LabPostType.valueOf(rs.getString("type")),
        rs.getString("title"), rs.getBoolean("professor_listed") ? rs.getString("professor_key") : null,
        rs.getString("professor_name"), List.of(rs.getString("department").split(", ")), rs.getString("research_field"),
        Arrays.stream((String[]) rs.getArray("targets").getArray()).map(LabTarget::valueOf).toList(),
        rs.getObject("starts_on", LocalDate.class), rs.getObject("ends_on", LocalDate.class),
        state == null ? null : RecruitState.valueOf(state), author, rs.getInt("comment_count"),
        rs.getTimestamp("created_at").toInstant());
  }
}
