package com.twinfang.sejongcampus.shop.infrastructure.repository;

import com.twinfang.sejongcampus.common.core.SearchQuery;
import com.twinfang.sejongcampus.common.core.SearchText;
import com.twinfang.sejongcampus.common.infrastructure.repository.SearchSql;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.infrastructure.repository.ReporterSql;
import com.twinfang.sejongcampus.shop.application.dto.request.AdminShopRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopResponse.Person;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopReviewResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopReportResponse;
import com.twinfang.sejongcampus.shop.core.AdminShopState;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.time.OffsetDateTime;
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

/** 관리자가 보고 고치는 구역, 가게, 한 줄 평, 신고. 숨긴 것과 학생이 지운 것도 준다 */
@Repository
@RequiredArgsConstructor
public class AdminShopRepository {

  private static final String OPEN_REPORT = "(t.shop_id = s.id OR t.review_id IN (SELECT w.id FROM shop_review w WHERE w.shop_id = s.id)) AND t.handled_at IS NULL";
  private static final String SELECT = "SELECT " + ShopSql.COLUMNS + ", s.hidden_reason, s.created_at, " + ShopSql.OPEN_REQUEST + " IS NOT NULL AS requested, "
      + "(SELECT count(*) FROM shop_review w WHERE w.shop_id = s.id) AS review_count, "
      + "(SELECT count(*) FROM shop_report t WHERE " + OPEN_REPORT + ") AS open_reports";
  private static final String FROM = " FROM shop s" + ShopSql.AREA + "WHERE ";
  private static final String MATCHED = """
      (CAST(:areaId AS uuid) IS NULL OR s.area_id = :areaId)
        AND CASE CAST(:state AS text) WHEN 'HIDDEN' THEN s.hidden_reason IS NOT NULL WHEN 'LISTED' THEN s.listed_at IS NOT NULL
          WHEN 'REQUESTED' THEN """ + " " + ShopSql.OPEN_REQUEST + " IS NOT NULL WHEN 'UNLISTED' THEN s.listed_at IS NULL AND " + ShopSql.OPEN_REQUEST + """
           IS NULL AND NOT EXISTS (SELECT 1 FROM shop_deal d WHERE d.shop_id = s.id)
          WHEN 'DEAL' THEN EXISTS (SELECT 1 FROM shop_deal d WHERE d.shop_id = s.id)
          WHEN 'REPORTED' THEN EXISTS (SELECT 1 FROM shop_report t WHERE """ + " " + OPEN_REPORT + ") ELSE TRUE END AND" + SearchSql.matches("s.query", "s.place_id");
  private static final String REVIEW = """
      SELECT w.*, m.student_id, m.name AS member_name, (SELECT count(*) FROM shop_report t WHERE t.review_id = w.id AND t.handled_at IS NULL) AS open_reports
      FROM shop_review w JOIN member m ON m.id = w.member_id """ + " ";

  private final JdbcClient jdbcClient;

  /** 신고가 있는 가게, 나중에 넣은 가게가 앞에 온다. 가게의 이름은 저장하지 않아 검색어로만 찾는다 */
  public Page<AdminShopResponse> find(String query, UUID areaId, AdminShopState state, Pageable pageable) {
    Map<String, Object> params = new HashMap<>();
    params.put("areaId", areaId);
    params.put("state", state == null ? null : state.name());
    params.put("patterns", patterns(query));
    List<AdminShopResponse> shops = jdbcClient.sql(SELECT + FROM + MATCHED + " ORDER BY open_reports DESC, s.created_at DESC, s.id LIMIT :limit OFFSET :offset")
        .params(params).param("viewerId", null).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> toShop(rs)).list();
    return new PageImpl<>(shops, pageable, jdbcClient.sql("SELECT count(*)" + FROM + MATCHED).params(params).query(Long.class).single());
  }

  public Optional<AdminShopResponse> findShop(UUID id) {
    return jdbcClient.sql(SELECT + FROM + "s.id = :id").param("id", id).param("viewerId", null).query((rs, row) -> toShop(rs)).optional();
  }

  /** 카카오 장소를 다시 연결하면 place_id도 바뀐다 */
  public void update(UUID id, AdminShopRequest request) {
    jdbcClient.sql("UPDATE shop SET place_id = :placeId, query = :query, kind = :kind, area_id = :areaId, ad = :ad WHERE id = :id")
        .params(ShopRepository.values(request.place())).param("ad", request.ad()).param("id", id).update();
  }

  public boolean isPlaceTaken(UUID id, String placeId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM shop WHERE place_id = :placeId AND id <> :id)").param("id", id).param("placeId", placeId).query(Boolean.class).single();
  }

  public void setHidden(UUID id, String reason) {
    jdbcClient.sql("UPDATE shop SET hidden_reason = :reason WHERE id = :id").param("id", id).param("reason", reason).update();
  }

  public List<AdminShopReviewResponse> findReviews(UUID shopId) {
    return jdbcClient.sql(REVIEW + "WHERE w.shop_id = :shopId ORDER BY open_reports DESC, w.created_at DESC, w.id")
        .param("shopId", shopId).query((rs, row) -> toReview(rs)).list();
  }

  public Optional<AdminShopReviewResponse> findReview(UUID id) {
    return jdbcClient.sql(REVIEW + "WHERE w.id = :id").param("id", id).query((rs, row) -> toReview(rs)).optional();
  }

  public void setReviewHidden(UUID id, String reason) {
    jdbcClient.sql("UPDATE shop_review SET hidden_reason = :reason WHERE id = :id").param("id", id).param("reason", reason).update();
  }

  /** open이면 처리 전인 신고를, 아니면 처리한 신고를 준다. shopId가 있으면 그 가게와 그 가게의 한 줄 평의 신고를 모두 준다 */
  public Page<ShopReportResponse> findReports(UUID shopId, Boolean open, Pageable pageable) {
    String where = """
         LEFT JOIN shop_review w ON w.id = t.review_id JOIN shop s ON s.id = coalesce(t.shop_id, w.shop_id)
        WHERE (CAST(:shopId AS uuid) IS NULL OR s.id = :shopId) AND (CAST(:open AS boolean) IS NULL OR (t.handled_at IS NULL) = :open)""";
    List<ShopReportResponse> reports = jdbcClient.sql("SELECT t.*, s.id AS place_id, s.query AS place_query, w.content, " + ReporterSql.COLUMNS + "FROM shop_report t"
            + ReporterSql.JOIN + where + " ORDER BY t.handled_at DESC NULLS FIRST, t.created_at DESC, t.id LIMIT :limit OFFSET :offset")
        .param("shopId", shopId).param("open", open).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> new ShopReportResponse(rs.getObject("id", UUID.class), rs.getObject("place_id", UUID.class), rs.getString("place_query"),
            rs.getObject("review_id", UUID.class), rs.getString("content"), rs.getString("reason"), rs.getString("detail"), ReporterSql.read(rs),
            instant(rs, "created_at"), instant(rs, "handled_at"), rs.getString("handled_by"))).list();
    long total = jdbcClient.sql("SELECT count(*) FROM shop_report t " + where).param("shopId", shopId).param("open", open).query(Long.class).single();
    return new PageImpl<>(reports, pageable, total);
  }

  /** 처리한 신고가 있었는지 돌려준다 */
  public boolean handleReports(UUID shopId, UUID reviewId, String adminName) {
    return jdbcClient.sql("""
            UPDATE shop_report SET handled_at = now(), handled_by = :adminName
            WHERE handled_at IS NULL AND (shop_id = CAST(:shopId AS uuid) OR review_id = CAST(:reviewId AS uuid))""")
        .param("shopId", shopId).param("reviewId", reviewId).param("adminName", adminName).update() > 0;
  }

  /** 이미 있는 이름이면 false다 */
  public boolean createArea(String name) {
    return jdbcClient.sql("""
            INSERT INTO shop_area (name, sort_order) SELECT :name, coalesce(max(sort_order), 0) + 1 FROM shop_area ON CONFLICT DO NOTHING""")
        .param("name", name).update() > 0;
  }

  public boolean isAreaNameTaken(UUID id, String name) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM shop_area WHERE name = :name AND id <> :id)").param("id", id).param("name", name).query(Boolean.class).single();
  }

  public void updateArea(UUID id, String name, boolean hidden) {
    jdbcClient.sql("UPDATE shop_area SET name = :name, hidden = :hidden WHERE id = :id").param("id", id).param("name", name).param("hidden", hidden).update();
  }

  /** 기호만 적은 검색어는 아무 가게와도 맞지 않는다 */
  private String[] patterns(String query) {
    List<String> words = SearchText.toWords(query);
    return words.isEmpty() && !query.isBlank() ? SearchQuery.NOTHING.patternArray() : words.stream().map(SearchText::toPattern).toArray(String[]::new);
  }

  private AdminShopResponse toShop(ResultSet rs) throws SQLException {
    return new AdminShopResponse(ShopSql.toShop(rs), rs.getBoolean("requested"), rs.getString("hidden_reason"), rs.getInt("review_count"),
        rs.getInt("open_reports"), instant(rs, "created_at"));
  }

  private AdminShopReviewResponse toReview(ResultSet rs) throws SQLException {
    return new AdminShopReviewResponse(rs.getObject("id", UUID.class), toPerson(rs), AuthorDisplay.valueOf(rs.getString("author_display")), rs.getString("content"),
        rs.getString("menu"), ShopReviewRepository.readMoods(rs), List.of(), rs.getInt("open_reports"), rs.getString("hidden_reason"), instant(rs, "deleted_at"),
        instant(rs, "created_at"));
  }

  private Person toPerson(ResultSet rs) throws SQLException {
    UUID id = rs.getObject("member_id", UUID.class);
    return id == null ? null : new Person(id, rs.getString("student_id"), rs.getString("member_name"));
  }

  private Instant instant(ResultSet rs, String column) throws SQLException {
    OffsetDateTime value = rs.getObject(column, OffsetDateTime.class);
    return value == null ? null : value.toInstant();
  }
}
