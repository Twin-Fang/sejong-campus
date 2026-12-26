package com.twinfang.sejongcampus.shop.infrastructure.repository;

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
  private static final String SELECT = "SELECT " + ShopSql.COLUMNS + ", s.source_id IS NOT NULL AS sourced, s.hidden_reason, s.created_at, "
      + "(SELECT count(*) FROM shop_review w WHERE w.shop_id = s.id) AS review_count, "
      + "(SELECT count(*) FROM shop_report t WHERE " + OPEN_REPORT + ") AS open_reports, m.id AS member_id, m.student_id, m.name AS member_name";
  private static final String FROM = " FROM shop s LEFT JOIN member m ON m.id = s.created_by " + ShopSql.AREA + " WHERE s.merged_into IS NULL AND ";
  private static final String MATCHED = """
      (CAST(:areaId AS uuid) IS NULL OR s.area_id = :areaId)
        AND CASE CAST(:state AS text) WHEN 'HIDDEN' THEN s.hidden_reason IS NOT NULL WHEN 'CLOSED' THEN s.closed_at IS NOT NULL WHEN 'ADDED' THEN s.source_id IS NULL
          WHEN 'DEAL' THEN EXISTS (SELECT 1 FROM shop_deal d WHERE d.shop_id = s.id)
          WHEN 'REPORTED' THEN EXISTS (SELECT 1 FROM shop_report t WHERE """ + " " + OPEN_REPORT + ") ELSE TRUE END AND" + SearchSql.matches("s.name", "s.address");

  private static final String REVIEW = """
      SELECT w.*, m.student_id, m.name AS member_name, (SELECT count(*) FROM shop_report t WHERE t.review_id = w.id AND t.handled_at IS NULL) AS open_reports
      FROM shop_review w JOIN member m ON m.id = w.member_id """ + " ";

  private final JdbcClient jdbcClient;

  /** 사람이 넣은 가게와 한 줄이 있는 가게가 앞에 온다 */
  public Page<AdminShopResponse> find(String query, UUID areaId, AdminShopState state, Pageable pageable) {
    Map<String, Object> params = new HashMap<>();
    params.put("areaId", areaId);
    params.put("state", state == null ? null : state.name());
    params.put("patterns", ShopRepository.patterns(query));
    List<AdminShopResponse> shops = jdbcClient.sql(SELECT + FROM + MATCHED + " ORDER BY open_reports DESC, review_count DESC, again_count DESC, s.source_id NULLS FIRST LIMIT :limit OFFSET :offset")
        .params(params).param("viewerId", null).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> toShop(rs)).list();
    return new PageImpl<>(shops, pageable, jdbcClient.sql("SELECT count(*)" + FROM + MATCHED).params(params).query(Long.class).single());
  }

  public Optional<AdminShopResponse> findShop(UUID id) {
    return jdbcClient.sql(SELECT + FROM + "s.id = :id").param("id", id).param("viewerId", null).query((rs, row) -> toShop(rs)).optional();
  }

  public UUID create(AdminShopRequest request) {
    return jdbcClient.sql("""
            INSERT INTO shop (name, kind, area_id, address, opens_at, closes_at, ad, edited)
            VALUES (:name, :kind, :areaId, :address, :opensAt, :closesAt, :ad, TRUE) RETURNING id""")
        .params(values(request)).query(UUID.class).single();
  }

  /** 고친 가게는 새 공공데이터로 덮어쓰지 않고, 닫은 것으로 보던 것도 푼다 */
  public void update(UUID id, AdminShopRequest request) {
    jdbcClient.sql("""
            UPDATE shop SET name = :name, kind = :kind, area_id = :areaId, address = :address, opens_at = :opensAt, closes_at = :closesAt, ad = :ad,
              edited = TRUE, closed_at = NULL WHERE id = :id""")
        .params(values(request)).param("id", id).update();
  }

  public void setHidden(UUID id, String reason) {
    jdbcClient.sql("UPDATE shop SET hidden_reason = :reason WHERE id = :id").param("id", id).param("reason", reason).update();
  }

  /** 한 줄 평, 또 갈래요, 저장, 제휴, 신고를 남길 가게로 옮긴다. 남길 가게에 없는 위치와 시각과 구역은 합치는 가게의 것을 쓴다 */
  public void merge(UUID id, UUID intoId) {
    List.of("UPDATE shop_review SET shop_id = :intoId WHERE shop_id = :id",
        "UPDATE shop_deal SET shop_id = :intoId WHERE shop_id = :id",
        "INSERT INTO shop_again (shop_id, member_id, created_at) SELECT :intoId, member_id, created_at FROM shop_again WHERE shop_id = :id ON CONFLICT DO NOTHING",
        "DELETE FROM shop_again WHERE shop_id = :id",
        "INSERT INTO shop_save (shop_id, member_id, created_at) SELECT :intoId, member_id, created_at FROM shop_save WHERE shop_id = :id ON CONFLICT DO NOTHING",
        "DELETE FROM shop_save WHERE shop_id = :id",
        // 같은 학생이 두 가게를 모두 신고했으면 하나만 남긴다
        """
            DELETE FROM shop_report t WHERE t.shop_id = :id AND t.handled_at IS NULL
              AND EXISTS (SELECT 1 FROM shop_report o WHERE o.shop_id = :intoId AND o.member_id = t.member_id AND o.handled_at IS NULL)""",
        "UPDATE shop_report SET shop_id = :intoId WHERE shop_id = :id",
        """
            UPDATE shop k SET latitude = coalesce(k.latitude, x.latitude), longitude = coalesce(k.longitude, x.longitude), opens_at = coalesce(k.opens_at, x.opens_at),
              closes_at = coalesce(k.closes_at, x.closes_at), area_id = coalesce(k.area_id, x.area_id), edited = TRUE
            FROM shop x WHERE k.id = :intoId AND x.id = :id""",
        "UPDATE shop SET merged_into = :intoId WHERE id = :id OR merged_into = :id")
        .forEach(sql -> jdbcClient.sql(sql).param("id", id).param("intoId", intoId).update());
  }

  public List<AdminShopReviewResponse> findReviews(UUID shopId) {
    return jdbcClient.sql(REVIEW + "WHERE w.shop_id = :shopId ORDER BY open_reports DESC, w.created_at DESC, w.id")
        .param("shopId", shopId).query((rs, row) -> toReview(rs)).list();
  }

  public Optional<AdminShopReviewResponse> findReview(UUID id) {
    return jdbcClient.sql(REVIEW + "WHERE w.id = :id").param("id", id).query((rs, row) -> toReview(rs)).optional();
  }

  public UUID findShopOfReview(UUID reviewId) {
    return jdbcClient.sql("SELECT shop_id FROM shop_review WHERE id = :id").param("id", reviewId).query(UUID.class).single();
  }

  public void setReviewHidden(UUID id, String reason) {
    jdbcClient.sql("UPDATE shop_review SET hidden_reason = :reason WHERE id = :id").param("id", id).param("reason", reason).update();
  }

  /** open이면 처리 전인 신고를, 아니면 처리한 신고를 준다. shopId가 있으면 그 가게와 그 가게의 한 줄 평의 신고를 모두 준다 */
  public Page<ShopReportResponse> findReports(UUID shopId, Boolean open, Pageable pageable) {
    String where = """
         LEFT JOIN shop_review w ON w.id = t.review_id JOIN shop s ON s.id = coalesce(t.shop_id, w.shop_id)
        WHERE (CAST(:shopId AS uuid) IS NULL OR s.id = :shopId) AND (CAST(:open AS boolean) IS NULL OR (t.handled_at IS NULL) = :open)""";
    List<ShopReportResponse> reports = jdbcClient.sql("SELECT t.*, s.id AS place_id, s.name AS place_name, w.content, " + ReporterSql.COLUMNS + "FROM shop_report t"
            + ReporterSql.JOIN + where + " ORDER BY t.handled_at DESC NULLS FIRST, t.created_at DESC, t.id LIMIT :limit OFFSET :offset")
        .param("shopId", shopId).param("open", open).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> new ShopReportResponse(rs.getObject("id", UUID.class), rs.getObject("place_id", UUID.class), rs.getString("place_name"),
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

  private Map<String, Object> values(AdminShopRequest request) {
    Map<String, Object> values = new HashMap<>();
    values.put("name", request.name().strip());
    values.put("kind", request.kind().name());
    values.put("areaId", request.areaId());
    values.put("address", request.address().strip());
    values.put("opensAt", request.opensAt());
    values.put("closesAt", request.closesAt());
    values.put("ad", request.ad());
    return values;
  }

  private AdminShopResponse toShop(ResultSet rs) throws SQLException {
    return new AdminShopResponse(ShopSql.toShop(rs), rs.getBoolean("sourced"), toPerson(rs), rs.getString("hidden_reason"), rs.getInt("review_count"),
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
