package com.twinfang.sejongcampus.shop.infrastructure.repository;

import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialSql;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopResponse;
import com.twinfang.sejongcampus.shop.core.ShopKind;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.UUID;

/** 가게, 제휴, 등록 요청을 읽는 SQL. 별칭은 가게가 s, 구역이 r, 제휴가 d, 공식 계정이 a, 요청이 q다 */
final class ShopSql {

  private static final String PLACE_URL = "https://place.map.kakao.com/";

  static final String DEAL_ENDED = "(d.ended_at IS NOT NULL OR coalesce(d.ends_on < (now() AT TIME ZONE 'Asia/Seoul')::date, FALSE))";
  /** 멈추거나 지우거나 차단한 단체의 제휴와 숨긴 제휴는 보이지 않는다. SQL에 :viewerId가 있어야 한다 */
  static final String DEAL_VISIBLE = "(d.hidden_reason IS NULL AND " + OfficialSql.VISIBLE + ")";
  private static final String DEALS = "FROM shop_deal d JOIN official_account a ON a.id = d.account_id WHERE d.shop_id = s.id AND " + DEAL_VISIBLE;
  /** 학생이 볼 수 있는 가게. 추천 맛집이거나 제휴가 있다 */
  static final String SHOWN = "(s.hidden_reason IS NULL AND (s.listed_at IS NOT NULL OR EXISTS (SELECT 1 " + DEALS + ")))";
  /** 추천받는 중인 요청 */
  static final String REQUEST_OPEN = "(q.registered_at IS NULL AND q.closed_at IS NULL AND q.expires_at > now())";
  static final String OPEN_REQUEST = "(SELECT q.id FROM shop_request q WHERE q.shop_id = s.id AND " + REQUEST_OPEN + " LIMIT 1)";
  /** 한 줄 평 w를 숨긴 까닭. 관리자가 내린 등록 요청의 한 줄 평도 숨긴 것과 같다 */
  static final String REVIEW_HIDDEN_REASON =
      "coalesce(w.hidden_reason, (SELECT q.closed_reason FROM shop_request q WHERE q.review_id = w.id AND q.closed_reason IS NOT NULL LIMIT 1))";
  static final String COLUMNS = """
      s.id AS shop_id, s.place_id, s.query, s.kind, s.area_id, r.name AS area, s.ad, s.listed_at IS NOT NULL AS listed,
        (SELECT count(*) FROM shop_again g WHERE g.shop_id = s.id) AS again_count, """
      + " (SELECT d.benefit " + DEALS + " AND NOT " + DEAL_ENDED + " ORDER BY d.created_at DESC LIMIT 1) AS deal ";
  static final String AREA = " LEFT JOIN shop_area r ON r.id = s.area_id AND NOT r.hidden ";

  private ShopSql() {
  }

  /** 제휴처럼 가게가 없을 수 있는 줄이면 null이다 */
  static ShopResponse toShop(ResultSet rs) throws SQLException {
    UUID id = rs.getObject("shop_id", UUID.class);
    String placeId = rs.getString("place_id");
    return id == null ? null : new ShopResponse(id, placeId, PLACE_URL + placeId, rs.getString("query"), ShopKind.valueOf(rs.getString("kind")),
        rs.getObject("area_id", UUID.class), rs.getString("area"), rs.getBoolean("ad"), rs.getBoolean("listed"), rs.getInt("again_count"), rs.getString("deal"));
  }
}
