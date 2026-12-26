package com.twinfang.sejongcampus.shop.infrastructure.repository;

import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopRequestResponse;
import com.twinfang.sejongcampus.shop.application.dto.response.AdminShopResponse.Person;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopResponse;
import com.twinfang.sejongcampus.shop.core.ShopFilter;
import com.twinfang.sejongcampus.shop.core.ShopRequestState;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.time.OffsetDateTime;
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

/** 추천 맛집으로 등록해 달라는 요청과 추천. 바꾸는 쪽은 먼저 가게의 줄을 잠근다 */
@Repository
@RequiredArgsConstructor
public class ShopRequestRepository {

  private static final String STATE = "CASE WHEN q.registered_at IS NOT NULL THEN 'LISTED' WHEN q.closed_at IS NOT NULL THEN 'CLOSED' WHEN "
      + ShopSql.REQUEST_OPEN + " THEN 'OPEN' ELSE 'ENDED' END AS state";
  private static final String VOTES = "(SELECT count(*) FROM shop_request_vote v WHERE v.request_id = q.id)";
  private static final String SELECT = "SELECT " + ShopSql.COLUMNS + ", q.id, q.member_id, q.review_id, q.created_at, q.expires_at, q.closed_reason, " + STATE + ", " + VOTES
      + " AS votes, EXISTS (SELECT 1 FROM shop_request_vote v WHERE v.request_id = q.id AND v.member_id = :viewerId) AS voted";
  private static final String FROM = " FROM shop_request q JOIN shop s ON s.id = q.shop_id" + ShopSql.AREA;
  private static final String ADMIN = SELECT + ", m.student_id, m.name AS member_name, w.content" + FROM
      + "JOIN member m ON m.id = q.member_id JOIN shop_review w ON w.id = q.review_id WHERE ";

  private final JdbcClient jdbcClient;

  public record Row(UUID id, ShopResponse shop, UUID memberId, UUID reviewId, int votes, boolean voted, ShopRequestState state, String closedReason, Instant expiresAt) {
  }

  /** 추천받는 중인 요청을 곧 끝나는 것부터 준다 */
  public Page<Row> findOpen(ShopFilter filter, UUID viewerId, Pageable pageable) {
    String where = FROM + "WHERE " + ShopSql.REQUEST_OPEN + " AND s.hidden_reason IS NULL AND" + ShopRepository.FILTERED;
    Map<String, Object> params = ShopRepository.params(filter);
    List<Row> rows = jdbcClient.sql(SELECT + where + " ORDER BY q.expires_at, q.id LIMIT :limit OFFSET :offset")
        .params(params).param("viewerId", viewerId).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> toRow(rs)).list();
    return new PageImpl<>(rows, pageable, jdbcClient.sql("SELECT count(*)" + where).params(params).query(Long.class).single());
  }

  /** 지난 days일 동안 요청한 것 가운데 등록하지 못한 것. 그 뒤에 등록했거나 다시 요청한 가게는 뺀다 */
  public List<Row> findMyEnded(UUID memberId, int days) {
    return jdbcClient.sql(SELECT + FROM + "WHERE q.member_id = :viewerId AND q.registered_at IS NULL AND NOT " + ShopSql.REQUEST_OPEN
            + " AND (q.closed_at IS NULL OR q.closed_reason IS NOT NULL) AND q.created_at > now() - make_interval(days => :days) AND s.hidden_reason IS NULL AND s.listed_at IS NULL"
            + " AND NOT EXISTS (SELECT 1 FROM shop_request n WHERE n.shop_id = q.shop_id AND n.created_at > q.created_at) ORDER BY q.created_at DESC")
        .param("viewerId", memberId).param("days", days).query((rs, row) -> toRow(rs)).list();
  }

  /** 숨긴 가게의 요청은 없는 것과 같다 */
  public Optional<Row> find(UUID id, UUID viewerId) {
    return jdbcClient.sql(SELECT + FROM + "WHERE q.id = :id AND s.hidden_reason IS NULL").param("id", id).param("viewerId", viewerId)
        .query((rs, row) -> toRow(rs)).optional();
  }

  public Optional<UUID> findOpenId(UUID shopId) {
    return jdbcClient.sql("SELECT q.id FROM shop_request q WHERE q.shop_id = :shopId AND " + ShopSql.REQUEST_OPEN).param("shopId", shopId).query(UUID.class).optional();
  }

  public UUID create(UUID shopId, UUID memberId, UUID reviewId, int hours) {
    return jdbcClient.sql("""
            INSERT INTO shop_request (shop_id, member_id, review_id, expires_at)
            VALUES (:shopId, :memberId, :reviewId, now() + make_interval(hours => :hours)) RETURNING id""")
        .param("shopId", shopId).param("memberId", memberId).param("reviewId", reviewId).param("hours", hours).query(UUID.class).single();
  }

  /** 이미 추천했으면 false다 */
  public boolean vote(UUID id, UUID memberId) {
    return jdbcClient.sql("INSERT INTO shop_request_vote (request_id, member_id) VALUES (:id, :memberId) ON CONFLICT DO NOTHING")
        .param("id", id).param("memberId", memberId).update() > 0;
  }

  public int countVotes(UUID id) {
    return jdbcClient.sql("SELECT count(*) FROM shop_request_vote WHERE request_id = :id").param("id", id).query(Integer.class).single();
  }

  /** 추천받는 중인 가게를 모두 잠근다. 잠그는 순서를 맞춰 서로 기다리지 않게 한다 */
  public void lockOpen() {
    jdbcClient.sql("SELECT s.id FROM shop s WHERE " + ShopSql.OPEN_REQUEST + " IS NOT NULL ORDER BY s.place_id FOR NO KEY UPDATE").query(UUID.class).list();
  }

  /** 추천을 required만큼 받은, 추천받는 중인 가게 */
  public List<UUID> findFilled(int required) {
    return jdbcClient.sql("SELECT q.shop_id FROM shop_request q JOIN shop s ON s.id = q.shop_id WHERE " + ShopSql.REQUEST_OPEN + " AND s.hidden_reason IS NULL AND "
            + VOTES + " >= :required")
        .param("required", required).query(UUID.class).list();
  }

  public record Registered(UUID id, UUID memberId) {
  }

  /** 가게의 마지막 요청을 등록한 것으로 바꾼다. 학생이 한 줄 평을 지운 요청은 그만둔 것이라 두고, 끝났거나 내린 요청은 관리자가 등록할 때만 여기에 온다 */
  public Optional<Registered> register(UUID shopId) {
    return jdbcClient.sql("""
            UPDATE shop_request SET registered_at = now(), closed_at = NULL, closed_reason = NULL WHERE registered_at IS NULL AND id = (
              SELECT q.id FROM shop_request q JOIN shop_review w ON w.id = q.review_id WHERE q.shop_id = :shopId AND w.deleted_at IS NULL ORDER BY q.created_at DESC LIMIT 1)
            RETURNING id, member_id""")
        .param("shopId", shopId).query(Registered.class).optional();
  }

  public void close(UUID id, String reason) {
    jdbcClient.sql("UPDATE shop_request SET closed_at = now(), closed_reason = :reason WHERE id = :id").param("id", id).param("reason", reason).update();
  }

  /** 요청하면서 쓴 한 줄 평을 지우면 추천받기를 그만둔다 */
  public void closeByReview(UUID reviewId) {
    jdbcClient.sql("UPDATE shop_request q SET closed_at = now() WHERE q.review_id = :reviewId AND " + ShopSql.REQUEST_OPEN).param("reviewId", reviewId).update();
  }

  public Page<AdminShopRequestResponse> findForAdmin(boolean open, int required, Pageable pageable) {
    String where = open ? ShopSql.REQUEST_OPEN : "NOT " + ShopSql.REQUEST_OPEN;
    List<AdminShopRequestResponse> requests = jdbcClient.sql(ADMIN + where + " ORDER BY q.created_at DESC, q.id LIMIT :limit OFFSET :offset")
        .param("viewerId", null).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> toAdmin(rs, required)).list();
    return new PageImpl<>(requests, pageable, jdbcClient.sql("SELECT count(*) FROM shop_request q WHERE " + where).query(Long.class).single());
  }

  public List<AdminShopRequestResponse> findByShop(UUID shopId, int required) {
    return jdbcClient.sql(ADMIN + "q.shop_id = :shopId ORDER BY q.created_at DESC").param("shopId", shopId).param("viewerId", null)
        .query((rs, row) -> toAdmin(rs, required)).list();
  }

  public Optional<AdminShopRequestResponse> findForAdmin(UUID id, int required) {
    return jdbcClient.sql(ADMIN + "q.id = :id").param("id", id).param("viewerId", null).query((rs, row) -> toAdmin(rs, required)).optional();
  }

  private Row toRow(ResultSet rs) throws SQLException {
    return new Row(rs.getObject("id", UUID.class), ShopSql.toShop(rs), rs.getObject("member_id", UUID.class), rs.getObject("review_id", UUID.class), rs.getInt("votes"),
        rs.getBoolean("voted"), ShopRequestState.valueOf(rs.getString("state")), rs.getString("closed_reason"), instant(rs, "expires_at"));
  }

  private AdminShopRequestResponse toAdmin(ResultSet rs, int required) throws SQLException {
    return new AdminShopRequestResponse(rs.getObject("id", UUID.class), ShopSql.toShop(rs),
        new Person(rs.getObject("member_id", UUID.class), rs.getString("student_id"), rs.getString("member_name")), rs.getString("content"), rs.getInt("votes"), required,
        ShopRequestState.valueOf(rs.getString("state")), rs.getString("closed_reason"), instant(rs, "created_at"), instant(rs, "expires_at"));
  }

  private Instant instant(ResultSet rs, String column) throws SQLException {
    return rs.getObject(column, OffsetDateTime.class).toInstant();
  }
}
