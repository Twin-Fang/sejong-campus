package com.twinfang.sejongcampus.market.infrastructure.repository;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityVisibility;
import com.twinfang.sejongcampus.market.application.dto.request.MarketItemRequest;
import com.twinfang.sejongcampus.market.application.dto.response.MarketItemSummaryResponse;
import com.twinfang.sejongcampus.market.core.BookCondition;
import com.twinfang.sejongcampus.market.core.SaleStatus;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 커뮤니티 글과 함께 읽어서 엔티티 없이 SQL로 읽고 쓴다
@Repository
@RequiredArgsConstructor
public class MarketItemRepository {

  // 이 게시판은 마이그레이션이 만든다
  public static final UUID BOARD_ID = UUID.fromString("5e1f0a3c-7b24-4c1d-9a60-181000000001");

  private static final String FROM = " FROM market_item i JOIN community_post p ON p.id = i.post_id JOIN member m ON m.id = p.member_id ";
  private static final String SELECT = """
      SELECT i.*, p.title, p.content, p.member_id, p.author_display, p.created_at, m.student_id, m.major, m.name AS member_name,
        (SELECT count(*) FROM community_comment c WHERE c.post_id = p.id AND """ + CommunityVisibility.COMMENT + ") AS comment_count" + FROM;

  private final JdbcClient jdbcClient;

  public record Detail(MarketItemSummaryResponse item, String content, boolean mine) {
  }

  // query가 비어 있으면 거르지 않는다. onSaleOnly면 거래가 끝난 책을 뺀다
  public Page<MarketItemSummaryResponse> findItems(String query, boolean onSaleOnly, UUID viewerId, Pageable pageable) {
    String where = """
        WHERE (CAST(:query AS text) IS NULL OR strpos(lower(p.title || ' ' || i.course), lower(:query)) > 0)
          AND (NOT :onSaleOnly OR i.status <> 'SOLD') AND """ + CommunityVisibility.POST;
    List<MarketItemSummaryResponse> items = jdbcClient.sql(SELECT + where + " ORDER BY p.created_at DESC, p.id LIMIT :limit OFFSET :offset")
        .param("query", query).param("onSaleOnly", onSaleOnly).param("viewerId", viewerId)
        .param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> toSummary(rs)).list();
    long total = jdbcClient.sql("SELECT count(*)" + FROM + where)
        .param("query", query).param("onSaleOnly", onSaleOnly).param("viewerId", viewerId)
        .query(Long.class).single();
    return new PageImpl<>(items, pageable, total);
  }

  public Optional<Detail> findItem(UUID postId, UUID viewerId) {
    return jdbcClient.sql(SELECT + "WHERE i.post_id = :postId AND " + CommunityVisibility.POST)
        .param("postId", postId).param("viewerId", viewerId)
        .query((rs, row) -> new Detail(toSummary(rs), rs.getString("content"), viewerId.equals(rs.getObject("member_id", UUID.class))))
        .optional();
  }

  public void create(UUID postId, MarketItemRequest request) {
    jdbcClient.sql("""
            INSERT INTO market_item (post_id, course, price, condition, place, status)
            VALUES (:postId, :course, :price, :condition, :place, 'ON_SALE')""")
        .param("postId", postId).param("course", request.course().strip()).param("price", request.price())
        .param("condition", request.condition().name()).param("place", request.place().strip())
        .update();
  }

  public void update(UUID postId, MarketItemRequest request) {
    jdbcClient.sql("UPDATE market_item SET course = :course, price = :price, condition = :condition, place = :place WHERE post_id = :postId")
        .param("postId", postId).param("course", request.course().strip()).param("price", request.price())
        .param("condition", request.condition().name()).param("place", request.place().strip())
        .update();
  }

  public void updateStatus(UUID postId, SaleStatus status) {
    jdbcClient.sql("UPDATE market_item SET status = :status WHERE post_id = :postId")
        .param("postId", postId).param("status", status.name())
        .update();
  }

  private MarketItemSummaryResponse toSummary(ResultSet rs) throws SQLException {
    String author = AuthorDisplay.valueOf(rs.getString("author_display"))
        .label(rs.getString("student_id"), rs.getString("major"), rs.getString("member_name"), null);
    return new MarketItemSummaryResponse(rs.getObject("post_id", UUID.class), rs.getString("title"), rs.getString("course"),
        rs.getInt("price"), BookCondition.valueOf(rs.getString("condition")), rs.getString("place"),
        SaleStatus.valueOf(rs.getString("status")), author, rs.getInt("comment_count"), rs.getTimestamp("created_at").toInstant(), null);
  }
}
