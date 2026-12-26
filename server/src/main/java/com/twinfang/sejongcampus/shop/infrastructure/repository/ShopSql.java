package com.twinfang.sejongcampus.shop.infrastructure.repository;

import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialSql;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopResponse;
import com.twinfang.sejongcampus.shop.core.ShopKind;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalTime;
import java.util.UUID;

/** 가게와 제휴를 읽는 SQL. 별칭은 가게가 s, 구역이 r, 제휴가 d, 공식 계정이 a다 */
final class ShopSql {

  private static final String NOW = "(now() AT TIME ZONE 'Asia/Seoul')::time";
  /** 여는 시각을 모르면 null이다 */
  static final String OPEN = "(CASE WHEN s.opens_at = s.closes_at THEN TRUE WHEN s.opens_at < s.closes_at THEN " + NOW + " >= s.opens_at AND " + NOW
      + " < s.closes_at ELSE " + NOW + " >= s.opens_at OR " + NOW + " < s.closes_at END)";
  static final String DEAL_ENDED = "(d.ended_at IS NOT NULL OR coalesce(d.ends_on < (now() AT TIME ZONE 'Asia/Seoul')::date, FALSE))";
  /** 멈추거나 지우거나 차단한 단체의 제휴와 숨긴 제휴는 보이지 않는다. SQL에 :viewerId가 있어야 한다 */
  static final String DEAL_VISIBLE = "(d.hidden_reason IS NULL AND " + OfficialSql.VISIBLE + ")";
  private static final String DEALS = "FROM shop_deal d JOIN official_account a ON a.id = d.account_id WHERE d.shop_id = s.id AND NOT " + DEAL_ENDED
      + " AND " + DEAL_VISIBLE;
  static final String HAS_DEAL = "EXISTS (SELECT 1 " + DEALS + ")";
  static final String COLUMNS = """
      s.id AS shop_id, s.name AS shop_name, s.kind, s.area_id, r.name AS area, s.address, s.latitude, s.longitude, s.opens_at, s.closes_at, s.ad,
        s.closed_at IS NOT NULL AS closed, (SELECT count(*) FROM shop_again g WHERE g.shop_id = s.id) AS again_count, """ + " " + OPEN + " AS open,"
      + " (SELECT d.benefit " + DEALS + " ORDER BY d.created_at DESC LIMIT 1) AS deal ";
  static final String AREA = " LEFT JOIN shop_area r ON r.id = s.area_id AND NOT r.hidden ";

  private ShopSql() {
  }

  /** 제휴처럼 가게가 없을 수 있는 줄이면 null이다 */
  static ShopResponse toShop(ResultSet rs) throws SQLException {
    UUID id = rs.getObject("shop_id", UUID.class);
    return id == null ? null : new ShopResponse(id, rs.getString("shop_name"), ShopKind.valueOf(rs.getString("kind")), rs.getObject("area_id", UUID.class),
        rs.getString("area"), rs.getString("address"), rs.getObject("latitude", Double.class), rs.getObject("longitude", Double.class),
        rs.getObject("opens_at", LocalTime.class), rs.getObject("closes_at", LocalTime.class), rs.getObject("open", Boolean.class), rs.getBoolean("ad"),
        rs.getBoolean("closed"), rs.getInt("again_count"), rs.getString("deal"));
  }
}
