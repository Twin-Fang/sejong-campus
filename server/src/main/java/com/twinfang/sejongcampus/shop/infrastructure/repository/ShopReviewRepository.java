package com.twinfang.sejongcampus.shop.infrastructure.repository;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.core.ReportReason;
import com.twinfang.sejongcampus.shop.application.dto.request.ShopReviewRequest;
import com.twinfang.sejongcampus.shop.application.dto.response.ShopReviewResponse;
import com.twinfang.sejongcampus.shop.core.ShopMood;
import com.twinfang.sejongcampus.shop.core.ShopReportReason;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.Arrays;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 학생이 보는 한 줄 평과 신고 넣기 */
@Repository
@RequiredArgsConstructor
public class ShopReviewRepository {

  // 추천 맛집이 아닌 가게의 글은 추천받는 중인 요청의 것만 남에게 보인다. 숨긴 글은 쓴 학생에게만 까닭과 함께 보인다. 차단은 커뮤니티의 글과 같은 규칙이다
  private static final String VISIBLE = """
       w.deleted_at IS NULL AND (w.hidden_reason IS NULL OR w.member_id = :viewerId)
        AND NOT EXISTS (SELECT 1 FROM community_block k WHERE k.member_id = :viewerId
          AND k.blocked_member_id = w.member_id AND k.anonymous = (w.author_display = 'ANONYMOUS'))
        AND EXISTS (SELECT 1 FROM shop s WHERE s.id = w.shop_id AND s.hidden_reason IS NULL AND (s.listed_at IS NOT NULL OR w.member_id = :viewerId
          OR EXISTS (SELECT 1 FROM shop_request q WHERE q.review_id = w.id AND """ + " " + ShopSql.REQUEST_OPEN + ")))";

  private final JdbcClient jdbcClient;

  public record Author(UUID memberId, AuthorDisplay display) {
  }

  /** 내가 쓴 것을 먼저, 그다음은 나중에 쓴 것부터 준다 */
  public Page<ShopReviewResponse> find(UUID shopId, UUID viewerId, Pageable pageable) {
    List<ShopReviewResponse> reviews = jdbcClient.sql("SELECT w.*, m.student_id, m.major, m.name FROM shop_review w JOIN member m ON m.id = w.member_id"
            + " WHERE w.shop_id = :shopId AND " + VISIBLE + " ORDER BY (w.member_id = :viewerId) DESC, w.created_at DESC, w.id LIMIT :limit OFFSET :offset")
        .param("shopId", shopId).param("viewerId", viewerId).param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> toReview(rs, viewerId)).list();
    long total = jdbcClient.sql("SELECT count(*) FROM shop_review w WHERE w.shop_id = :shopId AND " + VISIBLE)
        .param("shopId", shopId).param("viewerId", viewerId).query(Long.class).single();
    return new PageImpl<>(reviews, pageable, total);
  }

  /** 등록 요청에 함께 보일 한 줄 평 */
  public List<ShopReviewResponse> findVisible(Collection<UUID> ids, UUID viewerId) {
    return ids.isEmpty() ? List.of() : jdbcClient.sql("SELECT w.*, m.student_id, m.major, m.name FROM shop_review w JOIN member m ON m.id = w.member_id WHERE w.id IN (:ids) AND " + VISIBLE)
        .param("ids", ids).param("viewerId", viewerId).query((rs, row) -> toReview(rs, viewerId)).list();
  }

  public UUID findShopId(UUID id) {
    return jdbcClient.sql("SELECT shop_id FROM shop_review WHERE id = :id").param("id", id).query(UUID.class).single();
  }

  /** 가게에 남아 있는 한 줄 평 */
  public List<UUID> findIds(UUID shopId) {
    return jdbcClient.sql("SELECT id FROM shop_review WHERE shop_id = :shopId AND deleted_at IS NULL").param("shopId", shopId).query(UUID.class).list();
  }

  public Optional<Author> findVisibleAuthor(UUID id, UUID viewerId) {
    return jdbcClient.sql("SELECT w.member_id, w.author_display AS display FROM shop_review w WHERE w.id = :id AND " + VISIBLE)
        .param("id", id).param("viewerId", viewerId).query(Author.class).optional();
  }

  public boolean hasMine(UUID shopId, UUID memberId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM shop_review WHERE shop_id = :shopId AND member_id = :memberId AND deleted_at IS NULL)")
        .param("shopId", shopId).param("memberId", memberId).query(Boolean.class).single();
  }

  /** 지난 하루에 쓴 수. 지운 것도 센다 */
  public int countToday(UUID memberId) {
    return jdbcClient.sql("SELECT count(*) FROM shop_review WHERE member_id = :memberId AND created_at > now() - INTERVAL '1 day'")
        .param("memberId", memberId).query(Integer.class).single();
  }

  public UUID create(UUID shopId, UUID memberId, ShopReviewRequest request) {
    return jdbcClient.sql("""
            INSERT INTO shop_review (shop_id, member_id, author_display, content, menu, moods)
            VALUES (:shopId, :memberId, :display, :content, :menu, :moods) RETURNING id""")
        .param("shopId", shopId).param("memberId", memberId).param("display", request.authorDisplay().name())
        .param("content", request.content().strip()).param("menu", menuOf(request)).param("moods", moodsOf(request))
        .query(UUID.class).single();
  }

  public void update(UUID id, ShopReviewRequest request) {
    jdbcClient.sql("UPDATE shop_review SET content = :content, menu = :menu, moods = :moods WHERE id = :id")
        .param("id", id).param("content", request.content().strip()).param("menu", menuOf(request)).param("moods", moodsOf(request))
        .update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("UPDATE shop_review SET deleted_at = now() WHERE id = :id").param("id", id).update();
  }

  public void report(UUID id, UUID memberId, ReportReason reason, String detail) {
    report("review_id", id, memberId, reason.name(), detail);
  }

  public void reportShop(UUID shopId, UUID memberId, ShopReportReason reason, String detail) {
    report("shop_id", shopId, memberId, reason.name(), detail);
  }

  private void report(String column, UUID id, UUID memberId, String reason, String detail) {
    jdbcClient.sql("INSERT INTO shop_report (" + column + ", member_id, reason, detail) VALUES (:id, :memberId, :reason, :detail) ON CONFLICT DO NOTHING")
        .param("id", id).param("memberId", memberId).param("reason", reason).param("detail", detail == null ? "" : detail.strip())
        .update();
  }

  private String menuOf(ShopReviewRequest request) {
    return request.menu() == null ? "" : request.menu().strip();
  }

  private String[] moodsOf(ShopReviewRequest request) {
    return request.moods().stream().sorted().map(Enum::name).toArray(String[]::new);
  }

  static List<ShopMood> readMoods(ResultSet rs) throws SQLException {
    return Arrays.stream((String[]) rs.getArray("moods").getArray()).map(ShopMood::valueOf).toList();
  }

  private ShopReviewResponse toReview(ResultSet rs, UUID viewerId) throws SQLException {
    AuthorDisplay display = AuthorDisplay.valueOf(rs.getString("author_display"));
    return new ShopReviewResponse(rs.getObject("id", UUID.class), display.label(rs.getString("student_id"), rs.getString("major"), rs.getString("name"), null),
        display == AuthorDisplay.ANONYMOUS, viewerId.equals(rs.getObject("member_id", UUID.class)), rs.getString("content"), rs.getString("menu"),
        readMoods(rs), List.of(), rs.getTimestamp("created_at").toInstant(), rs.getString("hidden_reason"));
  }
}
