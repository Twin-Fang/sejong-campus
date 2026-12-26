package com.twinfang.sejongcampus.shop.infrastructure.repository;

import com.twinfang.sejongcampus.common.core.SearchQuery;
import com.twinfang.sejongcampus.common.core.SearchText;
import com.twinfang.sejongcampus.common.infrastructure.repository.SearchSql;
import com.twinfang.sejongcampus.shop.application.dto.request.NewShopRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopAreaResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopResponse;
import com.twinfang.sejongcampus.shop.core.ShopFilter;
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

/** 학생이 보는 가게, 또 갈래요, 저장 */
@Repository
@RequiredArgsConstructor
public class ShopRepository {

  // 새 공공데이터에서 빠진 가게는 하고 있는 제휴가 있거나 저장한 것만 보인다
  private static final String FILTERED = " FROM shop s" + ShopSql.AREA + """
      WHERE s.merged_into IS NULL AND s.hidden_reason IS NULL
        AND CASE WHEN CAST(:kind AS text) IS NULL THEN :bars OR s.kind <> 'BAR' ELSE s.kind = :kind END
        AND (CAST(:areaId AS uuid) IS NULL OR s.area_id = :areaId)
        AND (NOT :openNow OR """ + " " + ShopSql.OPEN + ")"
      + " AND (NOT :savedOnly OR EXISTS (SELECT 1 FROM shop_save v WHERE v.shop_id = s.id AND v.member_id = :viewerId))"
      + " AND (NOT :dealOnly OR " + ShopSql.HAS_DEAL + ") AND (s.closed_at IS NULL OR :savedOnly OR " + ShopSql.HAS_DEAL + ")"
      + " AND" + SearchSql.matches("s.name");
  // 또 갈래요가 많은 것, 한 줄이 있는 것, 학교에서 가까운 것 순서다
  private static final String ORDER = """
       ORDER BY (SELECT count(*) FROM shop_again g WHERE g.shop_id = s.id) DESC,
        EXISTS (SELECT 1 FROM shop_review w WHERE w.shop_id = s.id AND w.deleted_at IS NULL AND w.hidden_reason IS NULL) DESC,
        (s.latitude - 37.5503) ^ 2 + ((s.longitude - 127.0739) * 0.79) ^ 2 NULLS LAST, s.id LIMIT :limit OFFSET :offset""";

  // DISTINCT ON과 ORDER BY의 식이 글자까지 같아야 해서 칸의 크기는 파라미터 대신 숫자로 넣는다.
  // 지도를 한 변이 %1$d 미터인 칸으로 나누고 칸마다 하나를 고른다. 제휴하는 가게, 또 갈래요가 많은 가게, 한 줄이 있는 가게가 먼저다
  private static final String PINS = "SELECT DISTINCT ON (floor(s.latitude * 111000 / %1$d), floor(s.longitude * 88200 / %1$d)) s.id" + FILTERED + """
       AND s.latitude BETWEEN :south AND :north AND s.longitude BETWEEN :west AND :east
      ORDER BY floor(s.latitude * 111000 / %1$d), floor(s.longitude * 88200 / %1$d), """ + " " + ShopSql.HAS_DEAL + """
       DESC, (SELECT count(*) FROM shop_again g WHERE g.shop_id = s.id) DESC,
        EXISTS (SELECT 1 FROM shop_review w WHERE w.shop_id = s.id AND w.deleted_at IS NULL AND w.hidden_reason IS NULL) DESC, s.id""";
  private static final int MAX_PINS = 300;

  private final JdbcClient jdbcClient;

  public List<ShopAreaResponse> findAreas() {
    return jdbcClient.sql("SELECT id, name, hidden FROM shop_area ORDER BY sort_order").query(ShopAreaResponse.class).list();
  }

  public Page<ShopResponse> find(ShopFilter filter, UUID viewerId, Pageable pageable) {
    Map<String, Object> params = params(filter, viewerId);
    List<ShopResponse> shops = jdbcClient.sql("SELECT " + ShopSql.COLUMNS + FILTERED + ORDER)
        .params(params).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> ShopSql.toShop(rs)).list();
    return new PageImpl<>(shops, pageable, jdbcClient.sql("SELECT count(*)" + FILTERED).params(params).query(Long.class).single());
  }

  /** 지도에 겹치지 않게 보일 가게. bounds는 남, 서, 북, 동이고 cell은 칸의 한 변(미터)이다 */
  public List<ShopResponse> findPins(ShopFilter filter, double[] bounds, int cell, UUID viewerId) {
    return jdbcClient.sql("SELECT " + ShopSql.COLUMNS + " FROM shop s" + ShopSql.AREA + "WHERE s.id IN (" + PINS.formatted(cell) + ") ORDER BY " + ShopSql.HAS_DEAL + " DESC LIMIT :limit")
        .params(params(filter, viewerId))
        .param("south", bounds[0]).param("west", bounds[1]).param("north", bounds[2]).param("east", bounds[3])
        .param("limit", MAX_PINS)
        .query((rs, row) -> ShopSql.toShop(rs)).list();
  }

  private Map<String, Object> params(ShopFilter filter, UUID viewerId) {
    Map<String, Object> params = new HashMap<>();
    params.put("viewerId", viewerId);
    params.put("kind", filter.kind() == null ? null : filter.kind().name());
    params.put("bars", filter.bars());
    params.put("areaId", filter.areaId());
    params.put("openNow", filter.openNow());
    params.put("savedOnly", filter.savedOnly());
    params.put("dealOnly", filter.dealOnly());
    params.put("patterns", patterns(filter.query()));
    return params;
  }

  /** 합친 가게면 남긴 가게를 준다. 숨긴 가게는 없는 것과 같다 */
  public Optional<ShopResponse> findVisible(UUID id, UUID viewerId) {
    return jdbcClient.sql("SELECT " + ShopSql.COLUMNS + " FROM shop s" + ShopSql.AREA
            + "WHERE s.id = (SELECT coalesce(merged_into, id) FROM shop WHERE id = :id) AND s.hidden_reason IS NULL")
        .param("id", id).param("viewerId", viewerId)
        .query((rs, row) -> ShopSql.toShop(rs)).optional();
  }

  /** 많이 추천한 메뉴부터 준다 */
  public List<String> findMenus(UUID id) {
    return jdbcClient.sql("""
            SELECT menu FROM shop_review WHERE shop_id = :id AND menu <> '' AND deleted_at IS NULL AND hidden_reason IS NULL
            GROUP BY menu ORDER BY count(*) DESC, max(created_at) DESC LIMIT 3""")
        .param("id", id).query(String.class).list();
  }

  /** 같은 가게에 같은 것을 두 번 넣지 않게 한다 */
  public void lock(UUID id) {
    jdbcClient.sql("SELECT id FROM shop WHERE id = :id FOR NO KEY UPDATE").param("id", id).query(UUID.class).optional();
  }

  public UUID create(NewShopRequest request, UUID memberId) {
    return jdbcClient.sql("""
            INSERT INTO shop (name, kind, area_id, address, edited, created_by) VALUES (:name, :kind, :areaId, :address, TRUE, :memberId) RETURNING id""")
        .param("name", request.name().strip()).param("kind", request.kind().name()).param("areaId", request.areaId())
        .param("address", request.address().strip()).param("memberId", memberId)
        .query(UUID.class).single();
  }

  public void changeArea(UUID id, UUID areaId) {
    jdbcClient.sql("UPDATE shop SET area_id = :areaId WHERE id = :id").param("id", id).param("areaId", areaId).update();
  }

  public boolean isMarked(ShopMark mark, UUID id, UUID memberId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM " + mark.getTable() + " WHERE shop_id = :id AND member_id = :memberId)")
        .param("id", id).param("memberId", memberId).query(Boolean.class).single();
  }

  public void mark(ShopMark mark, UUID id, UUID memberId) {
    jdbcClient.sql("INSERT INTO " + mark.getTable() + " (shop_id, member_id) VALUES (:id, :memberId) ON CONFLICT DO NOTHING")
        .param("id", id).param("memberId", memberId).update();
  }

  public void unmark(ShopMark mark, UUID id, UUID memberId) {
    jdbcClient.sql("DELETE FROM " + mark.getTable() + " WHERE shop_id = :id AND member_id = :memberId")
        .param("id", id).param("memberId", memberId).update();
  }

  /** 기호만 적은 검색어는 아무 가게와도 맞지 않는다 */
  static String[] patterns(String query) {
    List<String> words = SearchText.toWords(query);
    return words.isEmpty() && !query.isBlank() ? SearchQuery.NOTHING.patternArray() : words.stream().map(SearchText::toPattern).toArray(String[]::new);
  }
}
