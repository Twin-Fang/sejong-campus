package com.twinfang.sejongcampus.shop.infrastructure.repository;

import com.twinfang.sejongcampus.official.core.OfficialKind;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialSql;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopDealRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDealResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDealResponse.Account;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDealResponse.Manage;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopDealResponse.Uploader;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopResponse;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 제휴. name은 매장이면 고를 때 친 검색어이고 아니면 적은 이름이다. 읽은 것에는 관리 정보가 들어 있으므로 부르는 쪽이 볼 사람에 맞게 뺀다 */
@Repository
@RequiredArgsConstructor
public class ShopDealRepository {

  private static final String SELECT = "SELECT " + ShopSql.COLUMNS + ", d.id, coalesce(s.query, d.name) AS name, d.benefit, d.terms, d.ends_on, "
      + ShopSql.DEAL_ENDED + " AS ended, d.hidden_reason, d.account_id, a.name AS account_name, a.kind AS account_kind, " + OfficialSql.LOGO_KEY + """
       AS logo_key, m.id AS uploader_id, m.student_id AS uploader_student_id, m.name AS uploader_name
      FROM shop_deal d JOIN official_account a ON a.id = d.account_id LEFT JOIN member m ON m.id = d.posted_by LEFT JOIN shop s ON s.id = d.shop_id
      """ + ShopSql.AREA + "WHERE ";
  // 학생에게는 숨긴 가게의 제휴도 보이지 않는다
  private static final String SHOWN = ShopSql.DEAL_VISIBLE + " AND s.hidden_reason IS NULL";
  private static final String ORDER = " ORDER BY ended, r.sort_order NULLS LAST, name, d.id";

  private final JdbcClient jdbcClient;

  /** 곧 끝나는 제휴 */
  public record Ending(UUID id, UUID accountId, String name, LocalDate endsOn) {
  }

  /** 읽은 줄. logoKey는 공개 주소로 바꾸기 전의 로고다 */
  public record Row(ShopDealResponse deal, String logoKey) {
  }

  /** 보는 학생에게 보이는 모든 제휴. 끝난 것은 뒤에 온다 */
  public List<Row> findShown(UUID viewerId) {
    return jdbcClient.sql(SELECT + SHOWN + ORDER).param("viewerId", viewerId).query((rs, row) -> toRow(rs)).list();
  }

  public List<Row> findShownByShop(UUID shopId, UUID viewerId) {
    return jdbcClient.sql(SELECT + SHOWN + " AND d.shop_id = :shopId" + ORDER).param("shopId", shopId).param("viewerId", viewerId)
        .query((rs, row) -> toRow(rs)).list();
  }

  public List<Row> findShownByAccount(UUID accountId, UUID viewerId) {
    return jdbcClient.sql(SELECT + SHOWN + " AND d.account_id = :accountId" + ORDER).param("accountId", accountId).param("viewerId", viewerId)
        .query((rs, row) -> toRow(rs)).list();
  }

  /** 맡은 학생이 보는 것. 숨긴 제휴도 준다 */
  public List<Row> findByAccount(UUID accountId, UUID viewerId) {
    return jdbcClient.sql(SELECT + "d.account_id = :accountId" + ORDER).param("accountId", accountId).param("viewerId", viewerId)
        .query((rs, row) -> toRow(rs)).list();
  }

  /** 관리자가 보는 모든 제휴. shopId가 있으면 그 가게의 것만 준다 */
  public List<Row> findAll(UUID shopId) {
    return jdbcClient.sql(SELECT + "(CAST(:shopId AS uuid) IS NULL OR d.shop_id = :shopId)" + ORDER).param("shopId", shopId).param("viewerId", null)
        .query((rs, row) -> toRow(rs)).list();
  }

  public Optional<ShopDealResponse> find(UUID id) {
    return jdbcClient.sql(SELECT + "d.id = :id").param("id", id).param("viewerId", null).query((rs, row) -> toRow(rs).deal()).optional();
  }

  /** 같은 단체가 이 매장과 하고 있는 제휴가 있는지. exceptId는 지금 고치는 제휴다 */
  public boolean hasOngoing(UUID accountId, UUID shopId, UUID exceptId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM shop_deal d WHERE d.account_id = :accountId AND d.shop_id = :shopId AND d.id IS DISTINCT FROM CAST(:exceptId AS uuid)"
            + " AND NOT " + ShopSql.DEAL_ENDED + ")")
        .param("accountId", accountId).param("shopId", shopId).param("exceptId", exceptId)
        .query(Boolean.class).single();
  }

  /** 이 매장과 제휴하고 있는 단체. 가게를 숨기거나 되돌릴 때 알린다 */
  public List<UUID> findOngoingAccounts(UUID shopId) {
    return jdbcClient.sql("SELECT DISTINCT d.account_id FROM shop_deal d WHERE d.shop_id = :shopId AND d.hidden_reason IS NULL AND NOT " + ShopSql.DEAL_ENDED)
        .param("shopId", shopId).query(UUID.class).list();
  }

  /** memberId는 실제로 올린 학생이고 관리자가 올리면 null이다 */
  public UUID create(UUID accountId, UUID shopId, ShopDealRequest request, UUID memberId) {
    return jdbcClient.sql("""
            INSERT INTO shop_deal (account_id, shop_id, name, benefit, terms, ends_on, posted_by)
            VALUES (:accountId, :shopId, :name, :benefit, :terms, :endsOn, :memberId) RETURNING id""")
        .params(new Values(shopId, request).map())
        .param("accountId", accountId).param("memberId", memberId)
        .query(UUID.class).single();
  }

  /** 끝난 제휴를 고치면 다시 시작한다 */
  public void update(UUID id, UUID shopId, ShopDealRequest request) {
    jdbcClient.sql("UPDATE shop_deal SET name = :name, benefit = :benefit, terms = :terms, ends_on = :endsOn, ended_at = NULL WHERE id = :id")
        .params(new Values(shopId, request).map()).param("id", id).update();
  }

  public void end(UUID id) {
    jdbcClient.sql("UPDATE shop_deal SET ended_at = now() WHERE id = :id AND ended_at IS NULL").param("id", id).update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("DELETE FROM shop_deal WHERE id = :id").param("id", id).update();
  }

  public void setHidden(UUID id, String reason) {
    jdbcClient.sql("UPDATE shop_deal SET hidden_reason = :reason WHERE id = :id").param("id", id).param("reason", reason).update();
  }

  /** 이 날에 끝나는, 학생에게 보이는 제휴 */
  public List<Ending> findEnding(LocalDate endsOn) {
    return jdbcClient.sql("""
            SELECT d.id, d.account_id, coalesce(s.query, d.name) AS name, d.ends_on
            FROM shop_deal d JOIN official_account a ON a.id = d.account_id LEFT JOIN shop s ON s.id = d.shop_id
            WHERE d.ends_on = :endsOn AND d.ended_at IS NULL AND d.hidden_reason IS NULL AND s.hidden_reason IS NULL AND a.open""")
        .param("endsOn", endsOn).query(Ending.class).list();
  }

  private record Values(UUID shopId, ShopDealRequest request) {

    Map<String, Object> map() {
      Map<String, Object> values = new HashMap<>();
      values.put("shopId", shopId);
      values.put("name", shopId == null ? request.name().strip() : null);
      values.put("benefit", request.benefit().strip());
      values.put("terms", request.terms() == null ? "" : request.terms().strip());
      values.put("endsOn", request.endsOn());
      return values;
    }
  }

  private Row toRow(ResultSet rs) throws SQLException {
    ShopResponse shop = ShopSql.toShop(rs);
    UUID uploaderId = rs.getObject("uploader_id", UUID.class);
    Uploader uploader = uploaderId == null ? null : new Uploader(uploaderId, rs.getString("uploader_student_id"), rs.getString("uploader_name"));
    return new Row(new ShopDealResponse(rs.getObject("id", UUID.class), rs.getString("name"), shop, rs.getString("benefit"), rs.getString("terms"),
        rs.getObject("ends_on", LocalDate.class), rs.getBoolean("ended"), null,
        new Account(rs.getObject("account_id", UUID.class), rs.getString("account_name"), OfficialKind.valueOf(rs.getString("account_kind")).getLabel(), null),
        new Manage(rs.getString("hidden_reason"), uploader)), rs.getString("logo_key"));
  }
}
