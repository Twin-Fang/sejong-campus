package com.twinfang.sejongcampus.shop.infrastructure.repository;

import com.twinfang.sejongcampus.common.infrastructure.repository.SearchSql;
import com.twinfang.sejongcampus.shop.application.dto.request.PlaceRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopAreaResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopPlaceResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopResponse;
import com.twinfang.sejongcampus.shop.core.ShopFilter;
import java.util.Collection;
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

  static final String FILTERED = """
       (CASE WHEN CAST(:kind AS text) IS NULL THEN :bars OR s.kind <> 'BAR' ELSE s.kind = :kind END
        AND (CAST(:areaId AS uuid) IS NULL OR s.area_id = :areaId)
        AND (s.place_id = ANY (CAST(:placeIds AS text[])) OR """ + SearchSql.matches("s.query") + "))";
  private static final String LISTED = " FROM shop s" + ShopSql.AREA + "WHERE s.listed_at IS NOT NULL AND s.hidden_reason IS NULL AND" + FILTERED;
  private static final String SAVED = " FROM shop s" + ShopSql.AREA + "JOIN shop_save v ON v.shop_id = s.id AND v.member_id = :viewerId WHERE " + ShopSql.SHOWN;

  private final JdbcClient jdbcClient;

  public List<ShopAreaResponse> findAreas() {
    return jdbcClient.sql("SELECT id, name, hidden FROM shop_area ORDER BY sort_order").query(ShopAreaResponse.class).list();
  }

  /** 추천 맛집. 또 갈래요가 많은 것, 나중에 등록한 것부터 준다. 제휴만 하는 매장은 들어 있지 않다 */
  public Page<ShopResponse> find(ShopFilter filter, UUID viewerId, Pageable pageable) {
    Map<String, Object> params = params(filter);
    List<ShopResponse> shops = jdbcClient.sql("SELECT " + ShopSql.COLUMNS + LISTED + " ORDER BY again_count DESC, s.listed_at DESC, s.id LIMIT :limit OFFSET :offset")
        .params(params).param("viewerId", viewerId).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> ShopSql.toShop(rs)).list();
    return new PageImpl<>(shops, pageable, jdbcClient.sql("SELECT count(*)" + LISTED).params(params).query(Long.class).single());
  }

  /** 저장한 가게를 나중에 저장한 것부터 준다. 제휴만 하는 매장과 술집도 있다 */
  public Page<ShopResponse> findSaved(UUID viewerId, Pageable pageable) {
    List<ShopResponse> shops = jdbcClient.sql("SELECT " + ShopSql.COLUMNS + SAVED + " ORDER BY v.created_at DESC, s.id LIMIT :limit OFFSET :offset")
        .param("viewerId", viewerId).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> ShopSql.toShop(rs)).list();
    return new PageImpl<>(shops, pageable, jdbcClient.sql("SELECT count(*)" + SAVED).param("viewerId", viewerId).query(Long.class).single());
  }

  static Map<String, Object> params(ShopFilter filter) {
    Map<String, Object> params = new HashMap<>();
    params.put("kind", filter.kind() == null ? null : filter.kind().name());
    params.put("bars", filter.bars());
    params.put("areaId", filter.areaId());
    params.put("placeIds", filter.placeIds().toArray(String[]::new));
    params.put("patterns", ShopFilter.patterns(filter.query()));
    return params;
  }

  /** 숨겼거나, 추천 맛집도 제휴 매장도 아니면 없는 것과 같다 */
  public Optional<ShopResponse> findVisible(UUID id, UUID viewerId) {
    return jdbcClient.sql("SELECT " + ShopSql.COLUMNS + " FROM shop s" + ShopSql.AREA + "WHERE s.id = :id AND " + ShopSql.SHOWN)
        .param("id", id).param("viewerId", viewerId)
        .query((rs, row) -> ShopSql.toShop(rs)).optional();
  }

  /** 장소 가운데 이미 있는 것. 학생이 볼 수 있는 가게이거나 추천받는 중인 것만 준다 */
  public List<ShopPlaceResponse> findPlaces(List<String> placeIds, UUID viewerId) {
    return jdbcClient.sql("SELECT * FROM (SELECT s.place_id, CASE WHEN " + ShopSql.SHOWN + " THEN s.id END AS shop_id, s.listed_at IS NOT NULL AS listed, "
            + ShopSql.OPEN_REQUEST + " AS request_id, s.kind, s.area_id FROM shop s WHERE s.hidden_reason IS NULL AND s.place_id IN (:placeIds)) t"
            + " WHERE t.shop_id IS NOT NULL OR t.request_id IS NOT NULL")
        .param("placeIds", placeIds).param("viewerId", viewerId).query(ShopPlaceResponse.class).list();
  }

  public record PlaceKey(UUID id, String placeId, String query) {
  }

  /** 카카오맵에서 다시 찾을 때 쓰는 값. 숨긴 가게는 빠진다 */
  public List<PlaceKey> findPlaceKeys(Collection<UUID> ids) {
    return jdbcClient.sql("SELECT id, place_id, query FROM shop WHERE id IN (:ids) AND hidden_reason IS NULL").param("ids", ids).query(PlaceKey.class).list();
  }

  /** 많이 추천한 메뉴부터 준다 */
  public List<String> findMenus(UUID id) {
    return jdbcClient.sql("""
            SELECT w.menu FROM shop_review w WHERE w.shop_id = :id AND w.menu <> '' AND w.deleted_at IS NULL AND """ + " " + ShopSql.REVIEW_HIDDEN_REASON + """
             IS NULL GROUP BY w.menu ORDER BY count(*) DESC, max(w.created_at) DESC LIMIT 3""")
        .param("id", id).query(String.class).list();
  }

  /** 가게를 잠근다. 같은 가게를 동시에 바꾸는 일은 여기서 차례를 기다린다 */
  public void lock(UUID id) {
    jdbcClient.sql("SELECT id FROM shop WHERE id = :id FOR NO KEY UPDATE").param("id", id).query(UUID.class).optional();
  }

  public record Claimed(UUID id, boolean listed, boolean hidden) {
  }

  /** 장소의 가게를 잠그고 준다. 없으면 넣는다. 등록도 제휴도 요청도 없는 가게면 새로 고른 검색어, 종류, 구역으로 바꾼다 */
  public Claimed claim(PlaceRequest place) {
    Map<String, Object> values = values(place);
    jdbcClient.sql("INSERT INTO shop (place_id, query, kind, area_id) VALUES (:placeId, :query, :kind, :areaId) ON CONFLICT (place_id) DO NOTHING").params(values).update();
    Claimed shop = jdbcClient.sql("SELECT id, listed_at IS NOT NULL AS listed, hidden_reason IS NOT NULL AS hidden FROM shop WHERE place_id = :placeId FOR NO KEY UPDATE")
        .param("placeId", place.placeId()).query(Claimed.class).single();
    jdbcClient.sql("UPDATE shop s SET query = :query, kind = :kind, area_id = :areaId WHERE s.id = :id AND s.listed_at IS NULL AND s.hidden_reason IS NULL"
            + " AND NOT EXISTS (SELECT 1 FROM shop_deal d WHERE d.shop_id = s.id) AND " + ShopSql.OPEN_REQUEST + " IS NULL")
        .params(values).param("id", shop.id()).update();
    return shop;
  }

  static Map<String, Object> values(PlaceRequest place) {
    Map<String, Object> values = new HashMap<>();
    values.put("placeId", place.placeId());
    values.put("query", place.query().strip());
    values.put("kind", place.kind().name());
    values.put("areaId", place.areaId());
    return values;
  }

  public void changeArea(UUID id, UUID areaId) {
    jdbcClient.sql("UPDATE shop SET area_id = :areaId WHERE id = :id").param("id", id).param("areaId", areaId).update();
  }

  public void setListed(UUID id) {
    jdbcClient.sql("UPDATE shop SET listed_at = now() WHERE id = :id AND listed_at IS NULL").param("id", id).update();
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
}
